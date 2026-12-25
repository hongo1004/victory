-- ============================================================
-- 福建省考备考工作台（个人免登录版）- Supabase 数据库初始化脚本
-- 在 Supabase 控制台 -> SQL Editor 中一次性执行
-- ============================================================

-- 清理旧结构（如果之前跑过旧版脚本）
drop table if exists public.mock_exams cascade;
drop table if exists public.wrong_questions cascade;
drop table if exists public.study_logs cascade;
drop table if exists public.knowledge_points cascade;
drop table if exists public.user_settings cascade;

-- ---------- 1. 用户设置（考试日期、目标分） ----------
create table public.user_settings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  exam_date date not null default '2027-03-15',
  target_xingce numeric not null default 75,
  target_shenlun numeric not null default 70,
  updated_at timestamptz not null default now(),
  unique (user_id)
);

-- ---------- 2. 知识点（艾宾浩斯复习调度） ----------
create table public.knowledge_points (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  section text not null,
  title text not null,
  learned_on date not null default current_date,
  interval_index int not null default 0,
  next_review date,
  review_count int not null default 0,
  status text not null default 'learning',
  created_at timestamptz not null default now()
);

-- ---------- 3. 每日学习记录 ----------
create table public.study_logs (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  log_date date not null default current_date,
  section text not null,
  content text,
  hours numeric not null default 0,
  accuracy numeric,
  note text,
  created_at timestamptz not null default now()
);

-- ---------- 4. 错题本 ----------
create table public.wrong_questions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  subject text not null,
  section text not null,
  stem text,
  image_path text,
  analysis text,
  status text not null default 'open',
  created_at timestamptz not null default now()
);

-- ---------- 5. 模考成绩 ----------
create table public.mock_exams (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null,
  exam_date date not null default current_date,
  subject text not null,
  total_score numeric not null,
  section_scores jsonb,
  note text,
  created_at timestamptz not null default now()
);

-- ---------- RLS：免登录个人版，允许匿名读写（网址不要对外公开） ----------
alter table public.user_settings enable row level security;
alter table public.knowledge_points enable row level security;
alter table public.study_logs enable row level security;
alter table public.wrong_questions enable row level security;
alter table public.mock_exams enable row level security;

create policy "anon all settings" on public.user_settings for all using (true) with check (true);
create policy "anon all knowledge_points" on public.knowledge_points for all using (true) with check (true);
create policy "anon all study_logs" on public.study_logs for all using (true) with check (true);
create policy "anon all wrong_questions" on public.wrong_questions for all using (true) with check (true);
create policy "anon all mock_exams" on public.mock_exams for all using (true) with check (true);

-- ---------- 错题图片存储桶 ----------
insert into storage.buckets (id, name, public)
values ('wrong-questions', 'wrong-questions', false)
on conflict (id) do nothing;

drop policy if exists "own images select" on storage.objects;
drop policy if exists "own images insert" on storage.objects;
drop policy if exists "own images update" on storage.objects;
drop policy if exists "own images delete" on storage.objects;

create policy "anon images all" on storage.objects
  for all using (bucket_id = 'wrong-questions') with check (bucket_id = 'wrong-questions');
