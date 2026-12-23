-- PetConnect migration 010: a description for every service.
--
-- Safe to run more than once. It adds one column and deletes nothing. Only the 13 sample services from schema.sql
-- get a text here, and only while theirs is empty. Every other business writes its own in the app.
-- Run after 009.

begin;

alter table public.services add column if not exists description text not null default '';
alter table public.services drop constraint if exists services_description_length;
alter table public.services add constraint services_description_length check (char_length(description) <= 600);

update public.services s set description = t.description
from (values
  (1, 'Bath & grooming', 'A warm bath with pet shampoo, blow dry and a full brush out. We also clean the ears and tidy the face and paws, so your pet goes home fresh and comfortable.'),
  (1, 'Full grooming', 'Our complete care visit: bath, blow dry, brushing, haircut, nail trimming and ear cleaning. Tell us the style you like before we start. Good for long-haired pets every 6 to 8 weeks.'),
  (1, 'Nail trimming', 'Careful trimming and smoothing of all nails. A quick visit for pets whose nails click on the floor or catch on fabric.'),
  (2, 'Bath only', 'A gentle bath with pet shampoo and a towel and blow dry. No haircut included.'),
  (2, 'Full grooming', 'Bath, blow dry, brushing, haircut, nail trimming and ear cleaning in one visit. Tell us about any skin problems or fears when you arrive.'),
  (3, 'General check-up', 'The vet checks weight, temperature, teeth, ears, skin, heart and breathing, then talks with you about food and care. Please bring earlier health papers if you have them.'),
  (3, 'Annual vaccination', 'A short health check followed by the yearly vaccines your pet needs. Please bring the vaccination card. Your pet should be well on the day.'),
  (4, 'Half-day daycare', 'Up to 4 hours of supervised play and rest. Bring your pet''s own food if a meal falls within the visit. Vaccinations must be up to date.'),
  (4, 'Full-day daycare', 'Up to 8 hours of supervised play, rest and walks while you are at work. Bring your pet''s own food and tell us about any medicine. Vaccinations must be up to date.'),
  (5, '30-min walk', 'A 30 minute walk near your home, on a lead and at your dog''s own pace, with fresh water afterwards.'),
  (5, 'Home visit sitting', 'A sitter comes to your home for one hour to feed, play with and clean up after your pet. Good for cats and other pets that prefer to stay at home.'),
  (6, 'Consultation', 'Talk to the vet about an illness, injury or question. Includes an examination and advice on treatment. Tests and medicine are charged separately.'),
  (6, 'Dental cleaning', 'Removal of plaque and tartar and a check of teeth and gums. The vet first examines your pet and explains how to prepare. Extra treatment is agreed with you before it is done.')
) as t (shop, name, description)
where s.provider_id = ('00000000-0000-0000-0000-00000000000' || t.shop)::uuid
  and s.name = t.name
  and s.description = '';

commit;

-- ---------------------------------------------------------------- result
-- Every row should say OK.
select rule, case when ok then 'OK' else 'CHECK' end as result
from (values
  ('Services have a description', exists (select from information_schema.columns
     where table_schema = 'public' and table_name = 'services' and column_name = 'description')),
  ('Visitors can read it', has_column_privilege('anon', 'public.services', 'description', 'select'))
) as checks (rule, ok);
