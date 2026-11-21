# Study Time – AI Student Study Planner

Study Time is a Flutter-based student study planner that helps students organize their academic tasks, manage their timetable, and generate personalized study plans using Artificial Intelligence.

## Features

- User Signup and Login
- Student Profile Management
- Task Management
- Timetable Management
- AI-Generated Personalized Study Plans
- AI Study Advice
- Study Plans based on selected subjects and available daily study time
- Task completion tracking
- Data persistence
- Backend API integration

## Technologies Used

- **Frontend:** Flutter & Dart
- **Backend:** Node.js, Express.js, TypeScript
- **Database:** MySQL
- **AI:** Google Gemini API
- **Deployment:** Vercel
- **Tools:** VS Code, Git, GitHub

## Project Structure

```text
Study-Time-AI-Student-Planner/
│
├── lib/
│   ├── models/
│   ├── screens/
│   └── services/
│
├── backend/
│   └── src/
│
├── pubspec.yaml
└── README.md
```

## How to Run the Flutter Application

1. Clone the repository:

```bash
git clone https://github.com/hasnain-saif/Study-Time-AI-Student-Planner.git
```

2. Open the project folder in VS Code.

3. Install Flutter dependencies:

```bash
flutter pub get
```

4. Run the application:

```bash
flutter run
```

## Backend Setup

1. Open the backend directory:

```bash
cd backend
```

2. Install dependencies:

```bash
npm install
```

3. Configure the environment variables in a `.env` file. Add your database configuration and Gemini API key.

4. Start the backend server using the configured development script.

## AI Integration

Study Time uses the Google Gemini API to generate personalized study plans according to the student's selected subjects and available study time. The backend processes the request and returns an AI-generated plan with study tasks and recommendations.

## Live Backend

https://study-time-ai-student-planner-theta.vercel.app

## Developer

**Hasnain Saif**  
BS Computer Science  
Riphah International University, Islamabad

## Academic Project

Semester Project – Mobile Application Development (MAD)
