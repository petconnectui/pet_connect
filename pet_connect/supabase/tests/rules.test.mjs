// Tests the database rules in an empty Postgres that runs inside Node.
// It never connects to Supabase. Run:  npm install  then  npm test
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { beforeEach, describe, it } from 'node:test';
import { PGlite } from '@electric-sql/pglite';

const sql = (file) => readFileSync(new URL(`../${file}`, import.meta.url), 'utf8');
const RULES = 'migrations/005_booking_and_access_rules.sql';
const NOTIFICATIONS = 'migrations/006_notifications.sql';

// The small part of Supabase that the SQL files rely on.
const SUPABASE = `
  create role anon nologin; create role authenticated nologin;
  create schema auth; create schema storage;
  create table auth.users (id uuid primary key default gen_random_uuid(), email text, raw_user_meta_data jsonb default '{}');
  create function auth.uid() returns uuid language sql stable as
    $$ select nullif(current_setting('app.uid', true), '')::uuid $$;
  create table storage.buckets (id text primary key, name text, public boolean);
  create table storage.objects (id uuid default gen_random_uuid(), bucket_id text, name text);
  alter table storage.objects enable row level security;
  create function storage.foldername(n text) returns text[] language sql as
    $$ select (string_to_array(n, '/'))[1:array_length(string_to_array(n, '/'), 1) - 1] $$;
  grant usage on schema auth, storage to anon, authenticated;
  grant insert, select, update on storage.objects to authenticated;
  create publication supabase_realtime;`;

const USERS = {
  anna: ['a0000000-0000-0000-0000-000000000001', 'owner'],
  ben: ['b0000000-0000-0000-0000-000000000002', 'owner'],
  paws: ['c0000000-0000-0000-0000-000000000003', 'provider'],
  vets: ['d0000000-0000-0000-0000-000000000004', 'provider'],
  admin: ['e0000000-0000-0000-0000-000000000005', 'admin'],
  newbie: ['f0000000-0000-0000-0000-000000000006', null],
};

let db, ids;

/** Runs SQL like the app does: signed in as [user], or signed out when null. */
async function as(user, query) {
  await db.exec('begin');
  try {
    await db.exec(`select set_config('app.uid', '${user ? USERS[user][0] : ''}', true);
                   set local role ${user ? 'authenticated' : 'anon'};`);
    const { rows } = await db.query(query);
    await db.exec('reset role; commit');
    return rows;
  } catch (e) {
    await db.exec('rollback');
    throw e;
  }
}
const one = async (query) => (await db.query(query)).rows[0];
const refused = (promise, message) => assert.rejects(promise, message ? { message } : undefined);
const nothing = async (promise) => assert.equal((await promise).length, 0);

const book = (user, o = {}) => as(user, `
  insert into bookings (owner_name, provider_id, provider_name, pet_id, pet_name, service_id, service_name, price, date, time)
  values ('x', '${o.shop ?? ids.paws}', 'x', '${o.pet ?? ids[user]}', 'Milo', '${o.service ?? ids.bath}', 'x',
          ${o.price ?? 800}, current_date + ${o.day ?? 3}, '${o.time ?? '10:00 AM'}') returning *`).then((r) => r[0]);
const setStatus = (user, id, status) => as(user, `update bookings set status = '${status}' where id = '${id}' returning *`);
const slot = (day = 3, time = '10:00 AM') =>
  one(`select status from slots where provider_id = '${ids.paws}' and date = current_date + ${day} and time = '${time}'`)
    .then((r) => r?.status);
/** What app versions before migration 005 send after every booking change. */
const oldAppSlot = (user, status, day = 3) => as(user, `
  insert into slots (provider_id, date, time, status) values ('${ids.paws}', current_date + ${day}, '10:00 AM', '${status}')
  on conflict (provider_id, date, time) do update set status = excluded.status`);
async function finish(id) {
  for (const s of ['accepted', 'checked_in', 'completed']) await setStatus('paws', id, s);
}

async function setup({ rules = true } = {}) {
  db = new PGlite();
  await db.exec(SUPABASE);
  for (const f of ['schema.sql', 'migrations/002_branding_images.sql', 'migrations/003_account_help.sql',
    'migrations/004_login_portals.sql']) await db.exec(sql(f));
  for (const [name, [id, role]] of Object.entries(USERS)) {
    await db.exec(`insert into auth.users (id, email, raw_user_meta_data) values ('${id}', '${name}@example.test', '{"name":"${name}"}');
                   ${role ? `update profiles set role = '${role}' where id = '${id}';` : ''}`);
  }
  if (rules) {
    await db.exec(sql(RULES));
    await db.exec(sql(NOTIFICATIONS));
  }
  const shop = async (u) => (await as(u, `insert into providers (business_name, user_id) values ('${u} shop', auth.uid()) returning id`))[0].id;
  const pet = async (u) => (await as(u, `insert into pets (name, notes) values ('Milo', 'private note') returning id`))[0].id;
  ids = { paws: await shop('paws'), vets: await shop('vets'), anna: await pet('anna'), ben: await pet('ben') };
  await as('admin', `update providers set verified = 'verified' where id = '${ids.paws}'`);
  ids.bath = (await as('paws', `insert into services (provider_id, name, price) values ('${ids.paws}', 'Bath', 800) returning id`))[0].id;
  ids.checkup = (await as('vets', `insert into services (provider_id, name, price) values ('${ids.vets}', 'Check-up', 500) returning id`))[0].id;
}

beforeEach(() => setup());

describe('bookings', () => {
  it('a normal visit goes from request to completed', async () => {
    const b = await book('anna');
    assert.match(b.code, /^#PC-\d{5}$/);
    assert.equal(b.status, 'pending');
    await finish(b.id);
    assert.equal((await one(`select status from bookings where id = '${b.id}'`)).status, 'completed');
  });

  it('price and names come from the database', async () => {
    const b = await book('anna', { price: 1 });
    assert.equal(b.price, 800);
    assert.deepEqual([b.owner_name, b.provider_name, b.service_name], ['anna', 'paws shop', 'Bath']);
  });

  it('a time can be booked only once, however it is written', async () => {
    await book('anna', { time: '09:00 AM' });
    await refused(book('ben', { time: '09:00 AM' }), /bookings_one_per_time/);
    await refused(book('ben', { time: '9:00 am' }), /bookings_one_per_time/);
  });

  it('a cancelled or declined time can be booked again', async () => {
    await setStatus('anna', (await book('anna')).id, 'cancelled');
    await setStatus('paws', (await book('ben')).id, 'declined');
    await book('anna');
  });

  it('wrong choices are refused', async () => {
    await refused(book('anna', { shop: ids.vets, service: ids.checkup }), /not taking bookings/);
    await refused(book('anna', { service: ids.checkup }), /no longer available/);
    await refused(book('anna', { pet: ids.ben }), /your own pets/);
    await refused(book('anna', { day: -2 }), /already passed/);
    await refused(book('anna', { time: 'soon' }), /valid time/);
    await as('paws', `update providers set accepting_bookings = false where id = '${ids.paws}'`);
    await refused(book('anna'), /not taking bookings/);
  });

  it('an owner can reschedule, and the provider must accept again', async () => {
    const b = await book('anna');
    await setStatus('paws', b.id, 'accepted');
    const [moved] = await as('anna', `update bookings set date = current_date + 4, status = 'pending' where id = '${b.id}' returning *`);
    assert.equal(moved.status, 'pending');
    assert.deepEqual([await slot(3), await slot(4)], ['available', 'booked']);
  });

  it('an owner cannot move to a taken or past time, or stay accepted', async () => {
    const b = await book('anna');
    await book('ben', { day: 4 });
    await refused(as('anna', `update bookings set date = current_date + 4, status = 'pending' where id = '${b.id}'`), /bookings_one_per_time/);
    await refused(as('anna', `update bookings set date = current_date - 4, status = 'pending' where id = '${b.id}'`), /already passed/);
    await refused(setStatus('anna', b.id, 'accepted'), /only cancel or reschedule/);
    await refused(as('anna', `update bookings set price = 1 where id = '${b.id}'`), /cannot be changed/);
  });

  it('a finished visit cannot be reopened', async () => {
    const b = await book('anna');
    await finish(b.id);
    await refused(setStatus('anna', b.id, 'pending'), /no longer be changed/);
    await refused(setStatus('paws', b.id, 'pending'), /cannot be changed to/);
  });

  it('a provider changes only the status, one step at a time', async () => {
    const b = await book('anna');
    await refused(setStatus('paws', b.id, 'completed'), /pending booking cannot be changed to completed/);
    await refused(as('paws', `update bookings set price = 1 where id = '${b.id}'`), /cannot be changed/);
    await refused(as('paws', `update bookings set date = current_date + 9 where id = '${b.id}'`), /only change the booking status/);
  });

  it('a pet or service with bookings can be deleted, and the booking keeps its names', async () => {
    const b = await book('anna');
    await as('anna', `delete from pets where id = '${ids.anna}'`);
    await as('paws', `delete from services where id = '${ids.bath}'`);
    const [c] = await setStatus('anna', b.id, 'cancelled');
    assert.deepEqual([c.pet_id, c.service_id, c.pet_name, c.service_name], [null, null, 'Milo', 'Bath']);
  });

  it('other people cannot see or change it', async () => {
    const b = await book('anna');
    for (const user of ['ben', 'vets']) {
      await nothing(as(user, `select * from bookings where id = '${b.id}'`));
      await nothing(setStatus(user, b.id, 'cancelled'));
    }
  });
});

describe('time slots', () => {
  it('follow the booking', async () => {
    const b = await book('anna');
    assert.equal(await slot(), 'booked');
    await setStatus('anna', b.id, 'cancelled');
    assert.equal(await slot(), 'available');
  });

  it('cannot be blocked or freed by other users', async () => {
    await oldAppSlot('ben', 'booked');
    assert.equal(await slot(), undefined);
    await book('anna');
    await nothing(as('ben', `update slots set status = 'available' returning id`));
    await nothing(as('vets', `update slots set status = 'available' returning id`));
    assert.equal(await slot(), 'booked');
  });

  it('the provider can add and remove a time, but not free a booked one', async () => {
    await oldAppSlot('paws', 'available');
    assert.equal(await slot(), 'available');
    await as('paws', `delete from slots where provider_id = '${ids.paws}'`);
    await book('anna');
    await oldAppSlot('paws', 'available');
    assert.equal(await slot(), 'booked');
  });

  it('app versions from before this migration keep working', async () => {
    const b = await book('anna');
    await oldAppSlot('anna', 'booked');
    assert.equal(await slot(), 'booked');
    await setStatus('anna', b.id, 'cancelled');
    await oldAppSlot('anna', 'available');
    assert.equal(await slot(), 'available');
  });
});

describe('reviews', () => {
  const review = (user, booking, shop, stars = 5) => as(user, `
    insert into reviews (booking_id, provider_id, stars) values ('${booking}', '${shop}', ${stars})`);

  it('a completed visit can be reviewed once and updates the rating', async () => {
    const b = await book('anna');
    await finish(b.id);
    await review('anna', b.id, ids.paws, 4);
    const p = await one(`select rating::float, review_count from providers where id = '${ids.paws}'`);
    assert.deepEqual(p, { rating: 4, review_count: 1 });
    await refused(review('anna', b.id, ids.paws), /reviews_booking_id_key/);
  });

  it('unfinished visits, other providers and other owners are refused', async () => {
    const b = await book('anna');
    await refused(review('anna', b.id, ids.paws), /row-level security/);
    await finish(b.id);
    await refused(review('anna', b.id, ids.vets), /row-level security/);
    await refused(review('ben', b.id, ids.paws), /row-level security/);
  });

  it('providers still cannot change their own rating or approval', async () => {
    await refused(as('paws', `update providers set rating = 5 where id = '${ids.paws}'`), /cannot change verification/);
    await refused(as('vets', `update providers set verified = 'verified' where id = '${ids.vets}'`), /cannot change verification/);
  });
});

describe('accounts', () => {
  it('a blocked owner can read only their own profile', async () => {
    const b = await book('anna');
    await as('admin', `update profiles set status = 'blocked' where id = '${USERS.anna[0]}'`);
    await refused(book('anna', { day: 5 }));
    for (const table of ['pets', 'bookings', 'providers', 'services', 'slots', 'reviews', 'chats', 'messages']) {
      await nothing(as('anna', `select * from ${table}`));
    }
    await nothing(setStatus('anna', b.id, 'cancelled'));
    await nothing(as('anna', `update profiles set status = 'active' returning id`));
    await refused(as('anna', `insert into storage.objects (bucket_id, name) values ('media', '${USERS.anna[0]}/a.png')`));
    assert.equal((await as('anna', `select status from profiles`))[0].status, 'blocked');
  });

  it('a blocked provider cannot be booked', async () => {
    await as('admin', `update profiles set status = 'blocked' where id = '${USERS.paws[0]}'`);
    await refused(book('anna'), /not taking bookings/);
  });

  it('a blocked admin loses admin access', async () => {
    await db.exec(`update profiles set status = 'blocked' where role = 'admin'`);
    assert.equal((await as('admin', `select * from profiles`)).length, 1);
  });

  it('pets are private', async () => {
    assert.equal((await as('anna', `select * from pets`)).length, 1);
    await nothing(as('ben', `select * from pets where owner_id = '${USERS.anna[0]}'`));
    await nothing(as('paws', `select * from pets`));
  });

  it('role, email and business rules', async () => {
    await refused(as('anna', `update profiles set role = 'admin'`), /only be chosen once/);
    await refused(as('anna', `update profiles set email = 'admin@example.test'`), /email cannot be changed/);
    await refused(as('anna', `insert into providers (business_name, user_id) values ('Fake', auth.uid())`), /Only service provider/);
    await as('anna', `update profiles set name = 'Anna', phone = '01700000000'`);
  });

  it('new accounts can still choose a role, sign in and upload', async () => {
    assert.equal((await as('newbie', `select login_portal('owner') as r`))[0].r, 'ok');
    assert.equal((await as('newbie', `select login_portal('provider') as r`))[0].r, 'wrong:owner');
    await as('newbie', `insert into storage.objects (bucket_id, name) values ('media', '${USERS.newbie[0]}/a.png')`);
  });

  it('visitors see nothing but can ask for help', async () => {
    for (const table of ['profiles', 'pets', 'bookings', 'providers']) await refused(as(null, `select * from ${table}`));
    await as(null, `insert into account_help_requests (name, phone) values ('Visitor', '01700000000')`);
    await nothing(as('anna', `select * from account_help_requests`));
  });

  it('owner and provider can chat; others cannot read it', async () => {
    const [chat] = await as('anna', `insert into chats (owner_id, provider_id) values (auth.uid(), '${ids.paws}') returning id`);
    await as('anna', `insert into messages (chat_id, text) values ('${chat.id}', 'Hello')`);
    await as('paws', `insert into messages (chat_id, text) values ('${chat.id}', 'Hi')`);
    assert.equal((await as('paws', `select last_message from chats`))[0].last_message, 'Hi');
    await nothing(as('ben', `select * from messages`));
  });

  it('deleting an account with bookings works', async () => {
    await book('anna');
    await db.exec(`delete from auth.users where id = '${USERS.paws[0]}'`);
    assert.equal((await one('select count(*)::int n from bookings')).n, 0);
  });
});

describe('notifications', () => {
  const inbox = (user) => as(user, 'select title, body, link, is_read from notifications order by created_at, title');
  const titles = async (user) => (await inbox(user)).map((n) => n.title);

  it('admins hear about new businesses, providers about approval', async () => {
    assert.deepEqual(await titles('admin'), ['New provider to review', 'New provider to review']);
    assert.match((await inbox('admin'))[0].link, /^\/admin\/verify\//);
    assert.deepEqual(await titles('paws'), ['Business approved']);
    await as('admin', `update providers set verified = 'suspended' where id = '${ids.paws}'`);
    await as('admin', `update providers set business_name = 'Renamed' where id = '${ids.paws}'`);
    assert.deepEqual(await titles('paws'), ['Business approved', 'Business suspended']);
  });

  it('each side hears about the other side of a booking', async () => {
    const b = await book('anna');
    await setStatus('paws', b.id, 'accepted');
    await as('anna', `update bookings set date = current_date + 4, status = 'pending' where id = '${b.id}'`);
    await setStatus('anna', b.id, 'cancelled');
    const second = await book('anna', { day: 5 });
    await setStatus('paws', second.id, 'declined');
    const third = await book('anna', { day: 6 });
    await finish(third.id);
    assert.deepEqual(await titles('paws'), ['Business approved', 'New booking request', 'Booking rescheduled',
      'Booking cancelled', 'New booking request', 'New booking request']);
    assert.deepEqual(await titles('anna'), ['Booking confirmed', 'Booking declined', 'Booking confirmed', 'Checked in',
      'Visit completed']);
    assert.match((await inbox('paws'))[1].body, /^anna booked Bath on \w{3}, \d{2} \w{3} at 10:00 AM\.$/);
  });

  it('people see only their own and can only mark them read', async () => {
    await book('anna');
    await nothing(as('anna', 'select * from notifications'));
    await nothing(as('vets', `select * from notifications where title = 'New booking request'`));
    await nothing(as('anna', `update notifications set is_read = true returning id`));
    const [n] = await as('paws', `update notifications set is_read = true where title = 'New booking request' returning is_read`);
    assert.equal(n.is_read, true);
    await refused(as('paws', `update notifications set title = 'x'`), /permission denied/);
    await refused(as('paws', `insert into notifications (user_id, title) values (auth.uid(), 'x')`), /permission denied/);
    await refused(as('paws', `delete from notifications`), /permission denied/);
    await refused(as('paws', `select notify(auth.uid(), 'x', '', '')`), /permission denied/);
    await refused(as(null, 'select * from notifications'), /permission denied/);
  });

  it('blocked accounts cannot read them', async () => {
    await as('admin', `update profiles set status = 'blocked' where id = '${USERS.paws[0]}'`);
    await nothing(as('paws', 'select * from notifications'));
  });

  it('the migration can run twice', async () => {
    const rows = (await db.exec(sql(NOTIFICATIONS))).at(-1).rows;
    assert.deepEqual(rows.map((r) => r.result), ['OK', 'OK', 'OK', 'OK']);
    assert.deepEqual(await titles('paws'), ['Business approved']);
  });
});

describe('running the migration', () => {
  it('can run twice and reports OK for every rule', async () => {
    await book('anna');
    const results = await db.exec(sql(RULES));
    const rows = results.at(-1).rows;
    assert.equal(rows.length, 8);
    assert.deepEqual(rows.filter((r) => r.result !== 'OK'), []);
    assert.equal(await slot(), 'booked');
  });

  it('changes nothing when two bookings already share a time', async () => {
    await setup({ rules: false });
    await book('anna');
    await book('ben');
    await refused(db.exec(sql(RULES)), /share the same time/);
    await db.exec('rollback');
    assert.equal((await one(`select count(*)::int n from pg_indexes where indexname = 'bookings_one_per_time'`)).n, 0);
    assert.equal((await one('select count(*)::int n from bookings')).n, 2);
  });

  it('fixes deleting a pet that has bookings', async () => {
    await setup({ rules: false });
    await book('anna');
    const remove = () => as('anna', `delete from pets where id = '${ids.anna}'`);
    await refused(remove(), /Owners can only change/);
    await db.exec(sql(RULES));
    await remove();
  });

  it('frees times that stayed booked after a cancelled visit', async () => {
    await setup({ rules: false });
    const b = await book('anna');
    await oldAppSlot('anna', 'booked');
    await setStatus('anna', b.id, 'cancelled');
    // The bug: before this migration the owner was not allowed to free the time.
    await refused(oldAppSlot('anna', 'available'), /row-level security/);
    assert.equal(await slot(), 'booked');
    await db.exec(sql(RULES));
    assert.equal(await slot(), 'available');
  });
});
