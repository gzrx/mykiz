# MyKIZ — Digital Student Accommodation Management for Kolej Ibu Zain

> 🌐 **Language:** English (this page) · [Bahasa Melayu](README.md)

> A one-stop digital platform that transforms how **Kolej Ibu Zain (KIZ)**, a premier residential college at **Universiti Kebangsaan Malaysia (UKM)**, manages student accommodation — and how its residents, many of them international students, connect with the college office.

---

## 📌 Academic Project Information

This system was developed as a **Final Year Project (Projek Ilmiah Tahun Akhir)** in partial fulfilment of the requirements for a **Bachelor's Degree in Software Engineering with Honours (Information System Development)**.

| | |
|---|---|
| **Student** | Muhammad Isaac Furqan bin Hali @ Haillin |
| **Faculty** | Faculty of Information Science and Technology (FTSM) |
| **University** | Universiti Kebangsaan Malaysia (UKM), Bangi |
| **Project Client / Stakeholder** | Ts. Dr. Nurhidayah binti Bahar — Principal of Kolej Ibu Zain & Senior Lecturer, FTSM |
| **Domain** | Student Accommodation Management System |

---

## 1. Executive Summary

**Kolej Ibu Zain (KIZ)** is a premier residential college at UKM whose community is made up largely of **international students**. Today, much of the college's accommodation administration — room applications, check-ins, facility bookings, complaints, and day-to-day announcements — is handled through manual, paper-based, and fragmented channels (physical forms, walk-ins, and informal chat messages).

**MyKIZ** digitalises this entire process into a single, coherent platform. It gives the **KIZ Office administrators** the tools to manage accommodation end-to-end, and gives **KIZ residents** a modern mobile app to apply for a room, check in, report facility issues, book shared amenities, and stay informed — all in one place. In doing so, MyKIZ acts as a **communication bridge** between the college office and a student population that is often navigating a new country and language for the first time.

---

## 2. Problem Background

Managing a busy residential college involves a constant flow of requests and information between staff and hundreds of residents. At KIZ, this is made harder by three realities:

- **Manual and fragmented processes.** Accommodation applications, check-in records, and complaints are tracked across paper forms, spreadsheets, and messaging apps — making records hard to search, easy to lose, and difficult to audit.
- **A largely international resident population.** New international students are unfamiliar with campus procedures, face language barriers, and need clear, self-service digital channels rather than in-person queues at the office.
- **Limited visibility for administrators.** Staff lack a real-time view of room occupancy, pending applications, and outstanding complaints, which slows decision-making and resource planning.

These gaps lead to delays, duplicated effort, poor record-keeping, and a frustrating first impression for students arriving from abroad.

---

## 3. Project Objectives

1. **To digitalise** the core student accommodation management processes of the KIZ Office — from room application and allocation through check-in, occupancy tracking, and check-out.
2. **To establish a direct communication bridge** between administrators and residents through announcements, complaint reporting with status tracking, and a college directory.
3. **To empower residents with self-service**, giving international students a mobile app to manage their accommodation, book facilities, and access emergency information independently.
4. **To provide administrators with real-time operational visibility** through dashboards covering occupancy, applications, bookings, and complaints.

---

## 4. Project Scope

MyKIZ is delivered as **three connected applications sharing one backend**, each targeting a distinct user of the KIZ ecosystem:

| Application | Users | Purpose |
|-------------|-------|---------|
| 📱 **MyKIZ Siswa** (Student mobile app) | KIZ residents | Apply for accommodation, check in via QR, report complaints, book facilities, view announcements & emergency info |
| 💻 **MyKIZ Admin** (Web portal) | KIZ Office staff | Manage applications, rooms, occupancy, bookings, complaints, announcements, and student records |
| ⚙️ **MyKIZ Backend** (REST API) | — | Central service enforcing security, business rules, and data integrity for both apps |

---

## 5. Key Features & Modules

MyKIZ is organised into functional modules that mirror the real workflows of the college office.

### 🏠 Accommodation & Room Management
The heart of the system. Students submit a **room application**; administrators **review, approve, or reject** it. Approved students are allocated to a physical **block → room → bed** structure that admins can manage directly. Administrators see a live **occupancy view** showing who lives where and which beds are vacant.

### 📲 QR-Based Check-In / Check-Out
On arrival, a student completes a **contactless check-in** by scanning a QR code, digitally recording their move-in without paperwork or a queue at the office. Check-out is handled the same way, keeping occupancy records accurate in real time.

### 🛠️ Complaint Management
Residents report facility issues (with a **category, location, and photo**) directly from their phone. Each complaint follows a clear lifecycle — **submitted → in progress → resolved** — with a full **event timeline** and resolution notes, so students always know the status of their request and staff maintain an auditable trail.

### 📢 Announcements
Administrators broadcast college-wide announcements (with images) that appear instantly on every resident's dashboard — replacing scattered notice boards and chat groups with a single trusted channel.

### 📅 Facility Bookings
Residents book shared amenities through a **time-slot availability** system. Administrators approve or reject bookings, block unavailable slots, process **no-shows**, and review **utilisation reports** and exports for planning.

### 👥 Student Management & Profiles
A central register of residents linked to their **faculty and programme** reference data, giving administrators a searchable directory of the student body and each student a personal profile.

### 🧭 College Directory
A browsable directory of KIZ **places and facilities** (with images) — helping newly arrived international students orient themselves around the college.

### 🚨 Emergency Information
Quick-access emergency contacts and guidance in the student app, an important safety net for residents who are far from home.

### 📊 Administrative Dashboards
Both the admin portal and student app open onto **dashboards** that surface the most relevant information at a glance — pending applications, occupancy, recent announcements, and outstanding complaints.

### 🔐 Security & Access Control
All access is protected by **JWT authentication** with **role-based access control**, cleanly separating what a *student* and an *admin* can see and do.

---

## 6. Significance of the Project

- **For the KIZ Office:** replaces manual, error-prone paperwork with a single auditable system, reduces administrative workload, and provides real-time visibility into occupancy and operations.
- **For KIZ residents (especially international students):** removes language and procedural barriers by offering clear, self-service digital workflows available anytime from a mobile phone — a welcoming first experience of campus life.
- **For UKM:** demonstrates a reusable, modern model for digitalising residential college administration that could be extended to other colleges on campus.

---

## 7. System Architecture

MyKIZ follows a **client–server architecture** built as a single monorepo. Two Flutter front-ends share common data models and a typed API client, and communicate with one Dart backend that owns all business logic and data.

```
┌─────────────────────────────────────────────────────────┐
│                   Client Applications                   │
│   ┌──────────────────┐        ┌──────────────────────┐  │
│   │   MyKIZ Admin    │        │    MyKIZ Siswa       │  │
│   │  (Flutter Web)   │        │  (Flutter Mobile)    │  │
│   └────────┬─────────┘        └──────────┬───────────┘  │
└────────────┼─────────────────────────────┼──────────────┘
             │        Shared Packages       │
             │  ┌──────────────┐  ┌───────────────────┐   │
             │  │  api_client  │→ │    shared_core    │   │
             │  │  (typed API) │  │  (domain models)  │   │
             │  └──────┬───────┘  └───────────────────┘   │
             ▼         ▼
┌─────────────────────────────────────────────────────────┐
│              Backend — REST API (Dart Frog)             │
│   Auth · Accommodation · Bookings · Complaints ·        │
│   Announcements · Directory · Students · Emergency      │
└───────────────┬─────────────────────────┬───────────────┘
                ▼                         ▼
        ┌──────────────┐         ┌──────────────────┐
        │  PostgreSQL  │         │      MinIO       │
        │  (database)  │         │  (image/object   │
        │              │         │     storage)     │
        └──────────────┘         └──────────────────┘
```

---

## 8. Technology Stack

| Layer | Technology | Rationale |
|-------|-----------|-----------|
| **Mobile & Web front-end** | Flutter (Riverpod, GoRouter) | One language and design system for both apps, native mobile + web from a single codebase |
| **Backend API** | Dart Frog | Type-safe, high-performance REST API sharing the same language as the front-end |
| **Database** | PostgreSQL | Reliable relational store for accommodation, bookings, and student records |
| **File storage** | MinIO | S3-compatible object storage for complaint and announcement images |
| **Security** | JWT (HMAC-SHA256), bcrypt | Stateless authentication and secure password hashing |
| **Shared code** | Freezed, json_serializable | Consistent, immutable domain models across all apps |
| **Tooling** | Melos (monorepo), Docker Compose | Coordinated multi-package development and one-command local infrastructure |
| **Quality** | glados (property-based testing), mocktail | Automated verification of correctness properties and behaviour |

> **Engineering note:** the entire platform — backend, web, and mobile — is written in a **single language (Dart)**, an intentional choice that maximises code reuse (shared models and API client) and keeps a solo developer productive across the full stack.

---

## 9. Repository Structure

```
mykiz/
├── docker-compose.yml     # Local infrastructure: PostgreSQL + MinIO
├── melos.yaml             # Monorepo workspace configuration
├── migrations/            # Versioned SQL schema (accommodation, bookings, complaints, …)
└── packages/
    ├── backend/           # Dart Frog REST API (business logic & services)
    ├── admin_web/         # MyKIZ Admin — Flutter Web portal
    ├── student_app/       # MyKIZ Siswa — Flutter mobile app
    ├── shared_core/       # Shared domain models & enums
    └── api_client/        # Typed HTTP client shared by both apps
```

---

## 10. Getting Started (Local Development)

**Prerequisites:** [Dart SDK](https://dart.dev/get-dart) ≥ 3.0, [Flutter](https://flutter.dev) (stable), [Docker](https://docs.docker.com/get-docker/), and Melos (`dart pub global activate melos`).

```bash
# 1. Clone and configure
git clone https://github.com/gzrx/mykiz.git
cd mykiz
cp .env.example .env

# 2. Start infrastructure (PostgreSQL + MinIO). Migrations run automatically.
docker compose up -d

# 3. Install dependencies & generate models
melos bootstrap
melos run build_runner

# 4. Seed demo accounts and sample data
melos run seed

# 5. Run the apps
cd packages/backend   && dart_frog dev                       # API  → :8080
cd packages/admin_web && flutter run -d chrome --web-port 3000  # Admin → :3000
cd packages/student_app && flutter run                        # Student app
```

**Demo accounts** (created by the seed script):

| Role | Identifier | Password |
|------|-----------|----------|
| Student | `A123456` | `password123` |
| Admin | `S98765` | `password123` |

---

## 11. Quality Assurance

MyKIZ is backed by an extensive automated test suite (**140+ test files** across the monorepo) using a **dual strategy**:

- **Property-based testing** (glados) verifies universal correctness properties (e.g. a complaint's status can never move backwards).
- **Unit tests** confirm specific behaviours and edge cases across the backend, shared models, and both apps.

```bash
melos run test      # Run the full suite across all packages
melos run analyze   # Static analysis
```

---

## 12. Acknowledgements

Sincere thanks to **Ts. Dr. Nurhidayah binti Bahar**, Principal of Kolej Ibu Zain and Senior Lecturer at FTSM, for serving as the project client and providing the real-world context, requirements, and feedback that shaped this system — and to the **Faculty of Information Science and Technology, Universiti Kebangsaan Malaysia**, for supporting this Final Year Project.

---

## License

Developed as a Final Year Project for Kolej Ibu Zain, Universiti Kebangsaan Malaysia. All rights reserved by the author and stakeholder.
