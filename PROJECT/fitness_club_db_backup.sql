--
-- PostgreSQL database dump
--

\restrict ab80rAIGuo8hQ46TgUBwzGxGK1vqpDwYH1hiHtDvHAUgfEgKa8s1ESJJkBgbxcn

-- Dumped from database version 18.6
-- Dumped by pg_dump version 19.0

-- Started on 2026-12-22 07:03:19

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- TOC entry 232 (class 1259 OID 16523)
-- Name: booking; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.booking (
    id_booking bigint NOT NULL,
    id_client bigint NOT NULL,
    id_lesson bigint NOT NULL,
    id_membership bigint NOT NULL,
    status character varying(20) NOT NULL,
    created_at timestamp without time zone DEFAULT CURRENT_TIMESTAMP NOT NULL,
    CONSTRAINT booking_status_check CHECK (((status)::text = ANY ((ARRAY['записан'::character varying, 'посещено'::character varying, 'отменено'::character varying])::text[])))
)
WITH (fillfactor='85');


ALTER TABLE public.booking OWNER TO postgres;

--
-- TOC entry 231 (class 1259 OID 16522)
-- Name: booking_id_booking_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.booking ALTER COLUMN id_booking ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.booking_id_booking_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 226 (class 1259 OID 16453)
-- Name: client; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.client (
    id_client bigint NOT NULL,
    last_name character varying(50) NOT NULL,
    first_name character varying(50) NOT NULL,
    patronymic character varying(50),
    phone character varying(20) NOT NULL,
    email character varying(100),
    birth_date date,
    CONSTRAINT client_birth_date_check CHECK ((birth_date >= '1930-01-01'::date))
);


ALTER TABLE public.client OWNER TO postgres;

--
-- TOC entry 225 (class 1259 OID 16452)
-- Name: client_id_client_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.client ALTER COLUMN id_client ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.client_id_client_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 222 (class 1259 OID 16430)
-- Name: hall; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.hall (
    id_hall smallint NOT NULL,
    name character varying(100) NOT NULL,
    capacity smallint NOT NULL,
    CONSTRAINT hall_capacity_check CHECK ((capacity > 0))
);


ALTER TABLE public.hall OWNER TO postgres;

--
-- TOC entry 221 (class 1259 OID 16429)
-- Name: hall_id_hall_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.hall ALTER COLUMN id_hall ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.hall_id_hall_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 230 (class 1259 OID 16493)
-- Name: lesson; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.lesson (
    id_lesson bigint NOT NULL,
    lesson_type character varying(20) NOT NULL,
    id_trainer smallint NOT NULL,
    id_hall smallint NOT NULL,
    lesson_date date NOT NULL,
    start_time time without time zone NOT NULL,
    end_time time without time zone NOT NULL,
    place_limit smallint,
    CONSTRAINT chk_lesson_time CHECK ((end_time > start_time)),
    CONSTRAINT lesson_lesson_type_check CHECK (((lesson_type)::text = ANY ((ARRAY['групповое'::character varying, 'персональное'::character varying])::text[]))),
    CONSTRAINT lesson_place_limit_check CHECK (((place_limit IS NULL) OR (place_limit > 0)))
);


ALTER TABLE public.lesson OWNER TO postgres;

--
-- TOC entry 229 (class 1259 OID 16492)
-- Name: lesson_id_lesson_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.lesson ALTER COLUMN id_lesson ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.lesson_id_lesson_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 228 (class 1259 OID 16468)
-- Name: membership; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.membership (
    id_membership bigint NOT NULL,
    id_client bigint NOT NULL,
    id_type smallint NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    remaining_visits smallint,
    status character varying(20) NOT NULL,
    CONSTRAINT chk_membership_dates CHECK ((end_date >= start_date)),
    CONSTRAINT membership_remaining_visits_check CHECK (((remaining_visits IS NULL) OR (remaining_visits >= 0))),
    CONSTRAINT membership_status_check CHECK (((status)::text = ANY ((ARRAY['активен'::character varying, 'истёк'::character varying, 'заблокирован'::character varying])::text[])))
)
WITH (fillfactor='85');


ALTER TABLE public.membership OWNER TO postgres;

--
-- TOC entry 227 (class 1259 OID 16467)
-- Name: membership_id_membership_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.membership ALTER COLUMN id_membership ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.membership_id_membership_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 220 (class 1259 OID 16413)
-- Name: membership_type; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.membership_type (
    id_type smallint NOT NULL,
    name character varying(100) NOT NULL,
    price numeric(10,2) NOT NULL,
    duration_days smallint NOT NULL,
    visit_limit smallint,
    included_services text,
    CONSTRAINT membership_type_duration_days_check CHECK ((duration_days > 0)),
    CONSTRAINT membership_type_price_check CHECK ((price >= (0)::numeric)),
    CONSTRAINT membership_type_visit_limit_check CHECK (((visit_limit IS NULL) OR (visit_limit > 0)))
);


ALTER TABLE public.membership_type OWNER TO postgres;

--
-- TOC entry 219 (class 1259 OID 16412)
-- Name: membership_type_id_type_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.membership_type ALTER COLUMN id_type ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.membership_type_id_type_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 224 (class 1259 OID 16442)
-- Name: trainer; Type: TABLE; Schema: public; Owner: postgres
--

CREATE TABLE public.trainer (
    id_trainer smallint NOT NULL,
    last_name character varying(50) NOT NULL,
    first_name character varying(50) NOT NULL,
    phone character varying(20),
    specialization character varying(100)
);


ALTER TABLE public.trainer OWNER TO postgres;

--
-- TOC entry 223 (class 1259 OID 16441)
-- Name: trainer_id_trainer_seq; Type: SEQUENCE; Schema: public; Owner: postgres
--

ALTER TABLE public.trainer ALTER COLUMN id_trainer ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME public.trainer_id_trainer_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- TOC entry 233 (class 1259 OID 16562)
-- Name: v_active_bookings; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_active_bookings AS
 SELECT b.id_booking,
    (((c.last_name)::text || ' '::text) || (c.first_name)::text) AS client_name,
    l.lesson_date,
    l.start_time,
    (((t.last_name)::text || ' '::text) || (t.first_name)::text) AS trainer_name,
    h.name AS hall_name,
    b.status
   FROM ((((public.booking b
     JOIN public.client c ON ((c.id_client = b.id_client)))
     JOIN public.lesson l ON ((l.id_lesson = b.id_lesson)))
     JOIN public.trainer t ON ((t.id_trainer = l.id_trainer)))
     JOIN public.hall h ON ((h.id_hall = l.id_hall)))
  WHERE ((b.status)::text <> 'отменено'::text);


ALTER VIEW public.v_active_bookings OWNER TO postgres;

--
-- TOC entry 234 (class 1259 OID 16567)
-- Name: v_lesson_load; Type: VIEW; Schema: public; Owner: postgres
--

CREATE VIEW public.v_lesson_load AS
 SELECT l.id_lesson,
    l.lesson_date,
    l.start_time,
    h.name AS hall_name,
    t.last_name AS trainer,
    COALESCE(l.place_limit, h.capacity) AS place_limit,
    count(b.id_booking) FILTER (WHERE ((b.status)::text <> 'отменено'::text)) AS booked,
    (COALESCE(l.place_limit, h.capacity) - count(b.id_booking) FILTER (WHERE ((b.status)::text <> 'отменено'::text))) AS free_places
   FROM (((public.lesson l
     JOIN public.hall h ON ((h.id_hall = l.id_hall)))
     JOIN public.trainer t ON ((t.id_trainer = l.id_trainer)))
     LEFT JOIN public.booking b ON ((b.id_lesson = l.id_lesson)))
  GROUP BY l.id_lesson, l.lesson_date, l.start_time, h.name, h.capacity, t.last_name, l.place_limit;


ALTER VIEW public.v_lesson_load OWNER TO postgres;

--
-- TOC entry 5115 (class 0 OID 16523)
-- Dependencies: 232
-- Data for Name: booking; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.booking (id_booking, id_client, id_lesson, id_membership, status, created_at) FROM stdin;
1	1	1	1	записан	2026-01-10 10:00:00
2	2	2	2	посещено	2026-01-10 11:00:00
3	4	3	4	записан	2026-01-11 09:00:00
4	7	1	7	отменено	2026-01-11 12:00:00
5	8	4	8	записан	2026-01-12 14:00:00
6	9	5	9	посещено	2026-01-12 15:00:00
7	10	6	10	записан	2026-01-13 08:00:00
8	1	7	1	записан	2026-01-13 09:30:00
9	2	8	2	отменено	2026-01-13 10:00:00
10	4	9	4	посещено	2026-01-14 11:00:00
\.


--
-- TOC entry 5109 (class 0 OID 16453)
-- Dependencies: 226
-- Data for Name: client; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.client (id_client, last_name, first_name, patronymic, phone, email, birth_date) FROM stdin;
1	Сидоров	Алексей	Иванович	+7-910-000-00-01	sidorov@mail.ru	1990-05-10
2	Иванова	Мария	Петровна	+7-910-000-00-02	\N	1985-08-22
3	Козлов	Дмитрий	\N	+7-910-000-00-03	kozlov@mail.ru	\N
4	Новикова	Елена	Сергеевна	+7-910-000-00-04	elena@mail.ru	1998-01-15
5	Морозов	Игорь	Андреевич	+7-910-000-00-05	morozov@mail.ru	1975-12-01
6	Волкова	Ольга	Ивановна	+7-910-000-00-06	\N	1992-03-30
7	Соколов	Павел	Николаевич	+7-910-000-00-07	sokolov@mail.ru	1988-11-11
8	Лебедев	Андрей	Викторович	+7-910-000-00-08	lebedev@mail.ru	2000-07-07
9	Фёдорова	Татьяна	Михайловна	+7-910-000-00-09	\N	1970-02-02
10	Белов	Кирилл	Алексеевич	+7-910-000-00-10	belov@mail.ru	1995-09-09
\.


--
-- TOC entry 5105 (class 0 OID 16430)
-- Dependencies: 222
-- Data for Name: hall; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.hall (id_hall, name, capacity) FROM stdin;
1	Главный зал	50
2	Зал групповых программ	25
3	Тренажёрный зал	40
4	Бассейн	20
\.


--
-- TOC entry 5113 (class 0 OID 16493)
-- Dependencies: 230
-- Data for Name: lesson; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.lesson (id_lesson, lesson_type, id_trainer, id_hall, lesson_date, start_time, end_time, place_limit) FROM stdin;
1	групповое	1	3	2026-01-15	18:00:00	19:00:00	15
2	групповое	2	2	2026-01-15	09:00:00	10:00:00	20
3	групповое	4	2	2026-01-15	18:00:00	19:00:00	20
4	персональное	1	3	2026-01-16	10:00:00	11:00:00	\N
5	персональное	3	4	2026-01-16	12:00:00	13:00:00	1
6	групповое	2	2	2026-01-17	09:00:00	10:00:00	15
7	групповое	4	2	2026-01-18	18:00:00	19:00:00	10
8	персональное	3	4	2026-01-19	10:00:00	11:00:00	\N
9	групповое	1	3	2026-01-20	18:00:00	19:00:00	15
10	групповое	2	2	2026-01-21	09:00:00	10:00:00	20
\.


--
-- TOC entry 5111 (class 0 OID 16468)
-- Dependencies: 228
-- Data for Name: membership; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.membership (id_membership, id_client, id_type, start_date, end_date, remaining_visits, status) FROM stdin;
1	1	1	2026-01-01	2026-01-31	\N	активен
2	2	2	2026-01-01	2026-01-31	10	активен
3	3	4	2025-12-01	2025-12-08	0	истёк
4	4	3	2026-01-01	2027-01-01	\N	активен
5	5	1	2025-11-01	2025-11-30	\N	истёк
6	6	2	2026-01-05	2026-02-04	5	заблокирован
7	7	1	2026-01-01	2026-01-31	\N	активен
8	8	4	2026-01-10	2026-01-17	1	активен
9	9	3	2025-06-01	2026-06-01	\N	активен
10	10	2	2026-01-01	2026-01-31	12	активен
\.


--
-- TOC entry 5103 (class 0 OID 16413)
-- Dependencies: 220
-- Data for Name: membership_type; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.membership_type (id_type, name, price, duration_days, visit_limit, included_services) FROM stdin;
1	Месяц безлимит	5000.00	30	\N	Тренажёрный зал, бассейн, сауна
2	Месяц 12 занятий	3500.00	30	12	Тренажёрный зал, групповые занятия
3	Год безлимит	40000.00	365	\N	Все услуги клуба
4	Пробное занятие	0.00	7	1	Одно групповое занятие
\.


--
-- TOC entry 5107 (class 0 OID 16442)
-- Dependencies: 224
-- Data for Name: trainer; Type: TABLE DATA; Schema: public; Owner: postgres
--

COPY public.trainer (id_trainer, last_name, first_name, phone, specialization) FROM stdin;
1	Иванов	Пётр	+7-900-111-22-33	Силовые тренировки
2	Смирнова	Анна	\N	Йога и растяжка
3	Кузнецов	Игорь	+7-900-222-33-44	Плавание
4	Петрова	Ольга	+7-900-333-44-55	Групповые программы
\.


--
-- TOC entry 5121 (class 0 OID 0)
-- Dependencies: 231
-- Name: booking_id_booking_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.booking_id_booking_seq', 11, true);


--
-- TOC entry 5122 (class 0 OID 0)
-- Dependencies: 225
-- Name: client_id_client_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.client_id_client_seq', 11, true);


--
-- TOC entry 5123 (class 0 OID 0)
-- Dependencies: 221
-- Name: hall_id_hall_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.hall_id_hall_seq', 4, true);


--
-- TOC entry 5124 (class 0 OID 0)
-- Dependencies: 229
-- Name: lesson_id_lesson_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.lesson_id_lesson_seq', 15, true);


--
-- TOC entry 5125 (class 0 OID 0)
-- Dependencies: 227
-- Name: membership_id_membership_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.membership_id_membership_seq', 12, true);


--
-- TOC entry 5126 (class 0 OID 0)
-- Dependencies: 219
-- Name: membership_type_id_type_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.membership_type_id_type_seq', 6, true);


--
-- TOC entry 5127 (class 0 OID 0)
-- Dependencies: 223
-- Name: trainer_id_trainer_seq; Type: SEQUENCE SET; Schema: public; Owner: postgres
--

SELECT pg_catalog.setval('public.trainer_id_trainer_seq', 4, true);


--
-- TOC entry 4939 (class 2606 OID 16535)
-- Name: booking booking_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT booking_pkey PRIMARY KEY (id_booking);


--
-- TOC entry 4920 (class 2606 OID 16466)
-- Name: client client_email_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client
    ADD CONSTRAINT client_email_key UNIQUE (email);


--
-- TOC entry 4922 (class 2606 OID 16464)
-- Name: client client_phone_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client
    ADD CONSTRAINT client_phone_key UNIQUE (phone);


--
-- TOC entry 4924 (class 2606 OID 16462)
-- Name: client client_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.client
    ADD CONSTRAINT client_pkey PRIMARY KEY (id_client);


--
-- TOC entry 4912 (class 2606 OID 16440)
-- Name: hall hall_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hall
    ADD CONSTRAINT hall_name_key UNIQUE (name);


--
-- TOC entry 4914 (class 2606 OID 16438)
-- Name: hall hall_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.hall
    ADD CONSTRAINT hall_pkey PRIMARY KEY (id_hall);


--
-- TOC entry 4933 (class 2606 OID 16507)
-- Name: lesson lesson_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lesson
    ADD CONSTRAINT lesson_pkey PRIMARY KEY (id_lesson);


--
-- TOC entry 4930 (class 2606 OID 16481)
-- Name: membership membership_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_pkey PRIMARY KEY (id_membership);


--
-- TOC entry 4908 (class 2606 OID 16428)
-- Name: membership_type membership_type_name_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.membership_type
    ADD CONSTRAINT membership_type_name_key UNIQUE (name);


--
-- TOC entry 4910 (class 2606 OID 16426)
-- Name: membership_type membership_type_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.membership_type
    ADD CONSTRAINT membership_type_pkey PRIMARY KEY (id_type);


--
-- TOC entry 4916 (class 2606 OID 16451)
-- Name: trainer trainer_phone_key; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trainer
    ADD CONSTRAINT trainer_phone_key UNIQUE (phone);


--
-- TOC entry 4918 (class 2606 OID 16449)
-- Name: trainer trainer_pkey; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.trainer
    ADD CONSTRAINT trainer_pkey PRIMARY KEY (id_trainer);


--
-- TOC entry 4945 (class 2606 OID 16537)
-- Name: booking uq_client_lesson; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT uq_client_lesson UNIQUE (id_client, id_lesson);


--
-- TOC entry 4935 (class 2606 OID 16509)
-- Name: lesson uq_hall_slot; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lesson
    ADD CONSTRAINT uq_hall_slot UNIQUE (id_hall, lesson_date, start_time);


--
-- TOC entry 4937 (class 2606 OID 16511)
-- Name: lesson uq_trainer_slot; Type: CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lesson
    ADD CONSTRAINT uq_trainer_slot UNIQUE (id_trainer, lesson_date, start_time);


--
-- TOC entry 4940 (class 1259 OID 16558)
-- Name: idx_booking_client; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_booking_client ON public.booking USING btree (id_client, status, created_at);


--
-- TOC entry 4941 (class 1259 OID 16561)
-- Name: idx_booking_created; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_booking_created ON public.booking USING btree (created_at);


--
-- TOC entry 4942 (class 1259 OID 16559)
-- Name: idx_booking_lesson_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_booking_lesson_active ON public.booking USING btree (id_lesson) WHERE ((status)::text <> 'отменено'::text);


--
-- TOC entry 4943 (class 1259 OID 16560)
-- Name: idx_booking_membership; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_booking_membership ON public.booking USING btree (id_membership);


--
-- TOC entry 4925 (class 1259 OID 16553)
-- Name: idx_client_name; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_client_name ON public.client USING btree (lower((last_name)::text));


--
-- TOC entry 4931 (class 1259 OID 16557)
-- Name: idx_lesson_date_time; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_lesson_date_time ON public.lesson USING btree (lesson_date, start_time);


--
-- TOC entry 4926 (class 1259 OID 16556)
-- Name: idx_membership_active; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_membership_active ON public.membership USING btree (id_client, end_date) WHERE ((status)::text = 'активен'::text);


--
-- TOC entry 4927 (class 1259 OID 16554)
-- Name: idx_membership_client; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_membership_client ON public.membership USING btree (id_client);


--
-- TOC entry 4928 (class 1259 OID 16555)
-- Name: idx_membership_type; Type: INDEX; Schema: public; Owner: postgres
--

CREATE INDEX idx_membership_type ON public.membership USING btree (id_type);


--
-- TOC entry 4950 (class 2606 OID 16538)
-- Name: booking booking_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT booking_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4951 (class 2606 OID 16543)
-- Name: booking booking_id_lesson_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT booking_id_lesson_fkey FOREIGN KEY (id_lesson) REFERENCES public.lesson(id_lesson) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4952 (class 2606 OID 16548)
-- Name: booking booking_id_membership_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.booking
    ADD CONSTRAINT booking_id_membership_fkey FOREIGN KEY (id_membership) REFERENCES public.membership(id_membership) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4948 (class 2606 OID 16517)
-- Name: lesson lesson_id_hall_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lesson
    ADD CONSTRAINT lesson_id_hall_fkey FOREIGN KEY (id_hall) REFERENCES public.hall(id_hall) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4949 (class 2606 OID 16512)
-- Name: lesson lesson_id_trainer_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.lesson
    ADD CONSTRAINT lesson_id_trainer_fkey FOREIGN KEY (id_trainer) REFERENCES public.trainer(id_trainer) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4946 (class 2606 OID 16482)
-- Name: membership membership_id_client_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_id_client_fkey FOREIGN KEY (id_client) REFERENCES public.client(id_client) ON UPDATE CASCADE ON DELETE RESTRICT;


--
-- TOC entry 4947 (class 2606 OID 16487)
-- Name: membership membership_id_type_fkey; Type: FK CONSTRAINT; Schema: public; Owner: postgres
--

ALTER TABLE ONLY public.membership
    ADD CONSTRAINT membership_id_type_fkey FOREIGN KEY (id_type) REFERENCES public.membership_type(id_type) ON UPDATE CASCADE ON DELETE RESTRICT;


-- Completed on 2026-12-22 07:03:19

--
-- PostgreSQL database dump complete
--

\unrestrict ab80rAIGuo8hQ46TgUBwzGxGK1vqpDwYH1hiHtDvHAUgfEgKa8s1ESJJkBgbxcn

