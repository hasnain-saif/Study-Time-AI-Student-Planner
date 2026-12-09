import jwt from "jsonwebtoken";
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import bcrypt from "bcryptjs";
import pool from "./config/database";
import adminRoutes from "./admin.routes";


dotenv.config();
let genAI: any = null;

async function getGeminiAI() {
  if (!genAI) {
    const { GoogleGenAI } = await import("@google/genai");

    genAI = new GoogleGenAI({
      apiKey: process.env.GEMINI_API_KEY,
    });
  }

  return genAI;
}

const app = express();

app.use(cors());
app.use(express.json());

// Home route
app.get("/", (req, res) => {
  res.json({
    message: "Study Time API is running!"
  });
});

// MySQL connection test
app.get("/db-test", async (req, res) => {
  try {
    const [rows] = await pool.query(
      "SELECT DATABASE() AS database_name"
    );

    res.json({
      message: "MySQL connected successfully!",
      database: rows
    });
  } catch (error) {
    console.error("Database error:", error);
    res.status(500).json({
      message: "MySQL connection failed"
    });
  }
});

// STUDENT SIGNUP API
app.post("/signup", async (req, res) => {
  try {
    const { full_name, email, password } = req.body;

    const father_name =
      req.body.father_name ?? req.body.fatherName ?? null;

    const sap_id =
      req.body.sap_id ?? req.body.sapId ?? null;

    const semester = req.body.semester ?? null;

    if (!full_name || !email || !password) {
      return res.status(400).json({
        message: "Name, email and password are required"
      });
    }

    if (password.length < 6) {
      return res.status(400).json({
        message: "Password must be at least 6 characters"
      });
    }

    const [existing]: any = await pool.execute(
      "SELECT id FROM students WHERE email = ?",
      [email]
    );

    if (existing.length > 0) {
      return res.status(409).json({
        message: "Email already registered"
      });
    }

    const hashedPassword = await bcrypt.hash(password, 10);

    const [result]: any = await pool.execute(
      `INSERT INTO students
       (full_name, father_name, sap_id, semester, email, password_hash)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [
        full_name,
        father_name,
        sap_id,
        semester,
        email,
        hashedPassword
      ]
    );

    res.status(201).json({
      message: "Student registered successfully!",
      student: {
        id: result.insertId,
        full_name,
        father_name,
        sap_id,
        semester,
        email
      }
    });

  } catch (error) {
    console.error("Signup error:", error);

    res.status(500).json({
      message: "Signup failed"
    });
  }
});

// STUDENT LOGIN API
app.post("/login", async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        message: "Email and password are required"
      });
    }

    const [rows]: any = await pool.execute(
      `SELECT id, full_name, father_name, sap_id,
              semester, email, password_hash
       FROM students WHERE email = ?`,
      [email]
    );

    if (rows.length === 0) {
      return res.status(401).json({
        message: "Invalid email or password"
      });
    }

    const student = rows[0];

    const passwordMatch = await bcrypt.compare(
      password,
      student.password_hash
    );

    if (!passwordMatch) {
      return res.status(401).json({
        message: "Invalid email or password"
      });
    }

    res.json({
      message: "Login successful!",
      student: {
        id: student.id,
        full_name: student.full_name,
        father_name: student.father_name,
        sap_id: student.sap_id,
        semester: student.semester,
        email: student.email
      }
    });

  } catch (error) {
    console.error("Login error:", error);

    res.status(500).json({
      message: "Login failed"
    });
  }
});

// ADD STUDY TASK API
app.post("/tasks", async (req, res) => {
  try {
    const {
      student_id,
      subject_id,
      title,
      description,
      due_date,
      duration_minutes,
      priority
    } = req.body;

    if (!student_id || !title) {
      return res.status(400).json({
        message: "Student ID and task title are required"
      });
    }

    const [result]: any = await pool.execute(
      `INSERT INTO study_tasks
       (student_id, subject_id, title, description,
        due_date, duration_minutes, priority, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, 'Pending')`,
      [
        student_id,
        subject_id || null,
        title,
        description || null,
        due_date || null,
        duration_minutes || null,
        priority || "Medium"
      ]
    );

    res.status(201).json({
      message: "Study task added successfully!",
      task_id: result.insertId
    });

  } catch (error) {
    console.error("Add task error:", error);

    res.status(500).json({
      message: "Failed to add study task"
    });
  }
});

// GET STUDY TASKS API
app.get("/tasks/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    const [tasks] = await pool.execute(
      `SELECT * FROM study_tasks
       WHERE student_id = ?
       ORDER BY created_at DESC`,
      [studentId]
    );

    res.json({
      message: "Study tasks fetched successfully!",
      tasks
    });

  } catch (error) {
    console.error("Get tasks error:", error);

    res.status(500).json({
      message: "Failed to fetch study tasks"
    });
  }
});

// UPDATE STUDY TASK STATUS API
app.put("/tasks/:id/status", async (req, res) => {
  try {
    const taskId = Number(req.params.id);
    const { status } = req.body;

    if (!Number.isInteger(taskId) || taskId <= 0) {
      return res.status(400).json({
        message: "Invalid task ID"
      });
    }

    if (!["Pending", "Completed"].includes(status)) {
      return res.status(400).json({
        message: "Status must be Pending or Completed"
      });
    }

    const [result]: any = await pool.execute(
      `UPDATE study_tasks
       SET status = ?, updated_at = CURRENT_TIMESTAMP
       WHERE id = ?`,
      [status, taskId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: "Study task not found"
      });
    }

    res.json({
      message: "Study task status updated successfully!",
      task_id: taskId,
      status
    });

  } catch (error) {
    console.error("Update task error:", error);

    res.status(500).json({
      message: "Failed to update study task"
    });
  }
});

// DELETE STUDY TASK API
app.delete("/tasks/:id", async (req, res) => {
  try {
    const taskId = Number(req.params.id);

    if (!Number.isInteger(taskId) || taskId <= 0) {
      return res.status(400).json({
        message: "Invalid task ID"
      });
    }

    const [result]: any = await pool.execute(
      "DELETE FROM study_tasks WHERE id = ?",
      [taskId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: "Study task not found"
      });
    }

    res.json({
      message: "Study task deleted successfully!",
      task_id: taskId
    });

  } catch (error) {
    console.error("Delete task error:", error);

    res.status(500).json({
      message: "Failed to delete study task"
    });
  }
});
// ADD SUBJECT API
app.post("/subjects", async (req, res) => {
  try {
    const { student_id, subject_name, color } = req.body;

    if (!student_id || !subject_name) {
      return res.status(400).json({
        message: "Student ID and subject name are required"
      });
    }

    const [result]: any = await pool.execute(
      `INSERT INTO subjects (student_id, subject_name, color)
       VALUES (?, ?, ?)`,
      [student_id, subject_name, color || null]
    );

    res.status(201).json({
      message: "Subject added successfully!",
      subject_id: result.insertId
    });

  } catch (error) {
    console.error("Add subject error:", error);

    res.status(500).json({
      message: "Failed to add subject"
    });
  }
});

// GET STUDENT SUBJECTS API

app.get("/subjects/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    const [subjects] = await pool.execute(
      `SELECT * FROM subjects
       WHERE student_id = ?
       ORDER BY created_at DESC`,
      [studentId]
    );

    res.json({
      message: "Subjects fetched successfully!",
      subjects
    });

  } catch (error) {
    console.error("Get subjects error:", error);

    res.status(500).json({
      message: "Failed to fetch subjects"
    });
  }
});

// UPDATE STUDENT SUBJECT API
app.put("/subjects/:subjectId", async (req, res) => {
  try {
    const subjectId = Number(req.params.subjectId);
    const studentId = Number(req.body.student_id);
    const subjectName = String(req.body.subject_name || "").trim();
    const color = req.body.color || "blue";

    if (
      !Number.isInteger(subjectId) || subjectId <= 0 ||
      !Number.isInteger(studentId) || studentId <= 0 ||
      !subjectName
    ) {
      return res.status(400).json({
        message: "Valid subject, student ID and subject name are required"
      });
    }

    const [result]: any = await pool.execute(
      `UPDATE subjects
       SET subject_name = ?, color = ?
       WHERE id = ? AND student_id = ?`,
      [subjectName, color, subjectId, studentId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: "Subject not found for this student"
      });
    }

    res.json({ message: "Subject updated successfully!" });
  } catch (error) {
    console.error("Update student subject error:", error);
    res.status(500).json({ message: "Failed to update subject" });
  }
});

// DELETE STUDENT SUBJECT API
app.delete("/subjects/:subjectId", async (req, res) => {
  let connection: any;

  try {
    const subjectId = Number(req.params.subjectId);
    const studentId = Number(req.body.student_id);

    if (
      !Number.isInteger(subjectId) || subjectId <= 0 ||
      !Number.isInteger(studentId) || studentId <= 0
    ) {
      return res.status(400).json({
        message: "Valid subject ID and student ID are required"
      });
    }

    connection = await pool.getConnection();
    await connection.beginTransaction();

    const [subjects]: any = await connection.execute(
      `SELECT id FROM subjects
       WHERE id = ? AND student_id = ?
       FOR UPDATE`,
      [subjectId, studentId]
    );

    if (subjects.length === 0) {
      await connection.rollback();
      return res.status(404).json({
        message: "Subject not found for this student"
      });
    }

    // Preserve existing tasks.
    await connection.execute(
      `UPDATE study_tasks
       SET subject_id = NULL
       WHERE subject_id = ? AND student_id = ?`,
      [subjectId, studentId]
    );

    // Preserve existing timetable entries.
    await connection.execute(
      `UPDATE timetable
       SET subject_id = NULL
       WHERE subject_id = ? AND student_id = ?`,
      [subjectId, studentId]
    );

    await connection.execute(
      `DELETE FROM subjects
       WHERE id = ? AND student_id = ?`,
      [subjectId, studentId]
    );

    await connection.commit();

    res.json({ message: "Subject deleted successfully!" });
  } catch (error) {
    if (connection) await connection.rollback();

    console.error("Delete student subject error:", error);
    res.status(500).json({ message: "Failed to delete subject" });
  } finally {
    if (connection) connection.release();
  }
});

// ADD TIMETABLE API
app.post("/timetable", async (req, res) => {
  try {
    const {
      student_id,
      subject_id,
      title,
      day_of_week,
      start_time,
      end_time,
      location
    } = req.body;

    if (
      !student_id ||
      !title ||
      !Number.isInteger(day_of_week) ||
      day_of_week < 1 ||
      day_of_week > 7 ||
      !start_time ||
      !end_time
    ) {
      return res.status(400).json({
        message: "Required timetable details are missing or invalid"
      });
    }

    const [result]: any = await pool.execute(
      `INSERT INTO timetable
       (student_id, subject_id, title, day_of_week,
        start_time, end_time, location)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        student_id,
        subject_id || null,
        title,
        day_of_week,
        start_time,
        end_time,
        location || null
      ]
    );

    res.status(201).json({
      message: "Timetable entry added successfully!",
      timetable_id: result.insertId
    });

  } catch (error) {
    console.error("Add timetable error:", error);

    res.status(500).json({
      message: "Failed to add timetable entry"
    });
  }
});

// GET STUDENT TIMETABLE API
app.get("/timetable/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    const [entries] = await pool.execute(
      `SELECT * FROM timetable
       WHERE student_id = ?
       ORDER BY day_of_week, start_time`,
      [studentId]
    );

    res.json({
      message: "Timetable fetched successfully!",
      timetable: entries
    });

  } catch (error) {
    console.error("Get timetable error:", error);

    res.status(500).json({
      message: "Failed to fetch timetable"
    });
  }
});

// UPDATE TIMETABLE API
app.put("/timetable/:id", async (req, res) => {
  try {
    const timetableId = Number(req.params.id);

    const {
      subject_id,
      title,
      day_of_week,
      start_time,
      end_time,
      location
    } = req.body;

    if (!Number.isInteger(timetableId) || timetableId <= 0) {
      return res.status(400).json({
        message: "Invalid timetable ID"
      });
    }

    if (
      !title ||
      !Number.isInteger(day_of_week) ||
      day_of_week < 1 ||
      day_of_week > 7 ||
      !start_time ||
      !end_time
    ) {
      return res.status(400).json({
        message: "Required timetable details are missing or invalid"
      });
    }

    const [result]: any = await pool.execute(
      `UPDATE timetable
       SET subject_id = ?, title = ?, day_of_week = ?,
           start_time = ?, end_time = ?, location = ?
       WHERE id = ?`,
      [
        subject_id || null,
        title,
        day_of_week,
        start_time,
        end_time,
        location || null,
        timetableId
      ]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: "Timetable entry not found"
      });
    }

    res.json({
      message: "Timetable updated successfully!",
      timetable_id: timetableId
    });

  } catch (error) {
    console.error("Update timetable error:", error);

    res.status(500).json({
      message: "Failed to update timetable"
    });
  }
});

// DELETE TIMETABLE API
app.delete("/timetable/:id", async (req, res) => {
  try {
    const timetableId = Number(req.params.id);

    if (!Number.isInteger(timetableId) || timetableId <= 0) {
      return res.status(400).json({
        message: "Invalid timetable ID"
      });
    }

    const [result]: any = await pool.execute(
      "DELETE FROM timetable WHERE id = ?",
      [timetableId]
    );

    if (result.affectedRows === 0) {
      return res.status(404).json({
        message: "Timetable entry not found"
      });
    }

    res.json({
      message: "Timetable deleted successfully!",
      timetable_id: timetableId
    });

  } catch (error) {
    console.error("Delete timetable error:", error);

    res.status(500).json({
      message: "Failed to delete timetable"
    });
  }
});

// GET STUDENT PROFILE API
app.get("/profile/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    const [rows]: any = await pool.execute(
      `SELECT id, full_name, father_name, sap_id,
              semester, email
       FROM students WHERE id = ?`,
      [studentId]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        message: "Student not found"
      });
    }

    res.json({
      message: "Profile fetched successfully",
      student: rows[0]
    });

  } catch (error) {
    console.error("Get profile error:", error);

    res.status(500).json({
      message: "Failed to fetch profile"
    });
  }
});

// UPDATE STUDENT PROFILE API
app.put("/profile/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    const full_name =
      req.body.full_name ?? req.body.fullName;

    const father_name =
      req.body.father_name ?? req.body.fatherName ?? null;

    const sap_id =
      req.body.sap_id ?? req.body.sapId ?? null;

    const semester = req.body.semester ?? null;

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    if (!full_name || String(full_name).trim().length === 0) {
      return res.status(400).json({
        message: "Full name is required"
      });
    }

    const [result]: any = await pool.execute(
      `UPDATE students
       SET full_name = ?, father_name = ?,
           sap_id = ?, semester = ?
       WHERE id = ?`,
      [
        String(full_name).trim(),
        father_name,
        sap_id,
        semester,
        studentId
      ]
    );

    if (result.affectedRows === 0) {
      const [check]: any = await pool.execute(
        "SELECT id FROM students WHERE id = ?",
        [studentId]
      );

      if (check.length === 0) {
        return res.status(404).json({
          message: "Student not found"
        });
      }
    }

    const [rows]: any = await pool.execute(
      `SELECT id, full_name, father_name, sap_id,
              semester, email
       FROM students WHERE id = ?`,
      [studentId]
    );

    res.json({
      message: "Profile updated successfully",
      student: rows[0]
    });

  } catch (error) {
    console.error("Update profile error:", error);

    res.status(500).json({
      message: "Failed to update profile"
    });
  }
});
// GET SAVED AI STUDY PLAN API
app.get("/ai-study-plan/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    const [rows]: any = await pool.execute(
      `SELECT selected_subjects, daily_minutes,
              plan_json, completed_items, updated_at
       FROM ai_study_plans
       WHERE student_id = ?`,
      [studentId]
    );

    res.json({
      message: "AI study plan fetched successfully",
      studyPlan: rows.length > 0 ? rows[0] : null
    });

  } catch (error) {
    console.error("Get AI study plan error:", error);

    res.status(500).json({
      message: "Failed to fetch AI study plan"
    });
  }
});

// SAVE AI STUDY PLAN API
app.put("/ai-study-plan/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    const selected_subjects =
      req.body.selected_subjects ??
      req.body.selectedSubjects ??
      [];

    const daily_minutes = Number(
      req.body.daily_minutes ??
      req.body.dailyMinutes ??
      120
    );

    const plan_json =
      req.body.plan_json ??
      req.body.plan ??
      [];

    const completed_items =
      req.body.completed_items ??
      req.body.completedItems ??
      [];

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    if (
      !Array.isArray(selected_subjects) ||
      !Array.isArray(completed_items)
    ) {
      return res.status(400).json({
        message: "Subjects and completed items must be arrays"
      });
    }

    if (
      !Number.isInteger(daily_minutes) ||
      daily_minutes < 1 ||
      daily_minutes > 1440
    ) {
      return res.status(400).json({
        message: "Daily study minutes must be between 1 and 1440"
      });
    }

    const [studentRows]: any = await pool.execute(
      "SELECT id FROM students WHERE id = ?",
      [studentId]
    );

    if (studentRows.length === 0) {
      return res.status(404).json({
        message: "Student not found"
      });
    }

    await pool.execute(
      `INSERT INTO ai_study_plans
       (student_id, selected_subjects, daily_minutes,
        plan_json, completed_items)
       VALUES (?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
         selected_subjects = VALUES(selected_subjects),
         daily_minutes = VALUES(daily_minutes),
         plan_json = VALUES(plan_json),
         completed_items = VALUES(completed_items),
         updated_at = CURRENT_TIMESTAMP`,
      [
        studentId,
        JSON.stringify(selected_subjects),
        daily_minutes,
        JSON.stringify(plan_json),
        JSON.stringify(completed_items)
      ]
    );

    res.json({
      message: "AI study plan saved successfully"
    });

  } catch (error) {
    console.error("Save AI study plan error:", error);

    res.status(500).json({
      message: "Failed to save AI study plan"
    });
  }
});

// GENERATE AI STUDY PLAN API
app.post("/ai-study-plan/generate/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);

    const selectedSubjects = req.body.selectedSubjects;
    const dailyMinutes = Number(req.body.dailyMinutes);

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    if (
      !Array.isArray(selectedSubjects) ||
      selectedSubjects.length === 0 ||
      !Number.isInteger(dailyMinutes) ||
      dailyMinutes < 1 ||
      dailyMinutes > 1440
    ) {
      return res.status(400).json({
        message: "Valid subjects and daily study minutes are required"
      });
    }

    if (
      !selectedSubjects.every(
        (subject: any) =>
          typeof subject === "string" && subject.trim().length > 0
      )
    ) {
      return res.status(400).json({
        message: "Invalid selected subjects"
      });
    }

    if (!process.env.GEMINI_API_KEY) {
      return res.status(500).json({
        message: "Gemini API key is not configured"
      });
    }

    const [studentRows]: any = await pool.execute(
      "SELECT id FROM students WHERE id = ?",
      [studentId]
    );

    if (studentRows.length === 0) {
      return res.status(404).json({
        message: "Student not found"
      });
    }

    // Fetch only this student's saved courses.
    const [subjectRows]: any = await pool.execute(
      `SELECT subject_name
       FROM subjects
       WHERE student_id = ?`,
      [studentId]
    );

    const ownedSubjects = new Map<string, string>(
      subjectRows.map((subject: any) => [
        String(subject.subject_name).trim().toLowerCase(),
        String(subject.subject_name).trim()
      ])
    );

    // Verify every selected course belongs to this student.
    const selectedSubjectNames: string[] = [];

    for (const subject of selectedSubjects as string[]) {
      const verifiedSubject = ownedSubjects.get(
        subject.trim().toLowerCase()
      );

      if (!verifiedSubject) {
        return res.status(400).json({
          message: `Course "${subject}" was not found in your courses`
        });
      }

      if (!selectedSubjectNames.includes(verifiedSubject)) {
        selectedSubjectNames.push(verifiedSubject);
      }
    }

    const [tasks]: any = await pool.execute(
      `SELECT t.id, t.title, t.description, t.due_date,
              t.duration_minutes, t.priority, t.status,
              s.subject_name
       FROM study_tasks t
       LEFT JOIN subjects s ON s.id = t.subject_id
       WHERE t.student_id = ?
       ORDER BY t.due_date ASC`,
      [studentId]
    );

    const [timetable]: any = await pool.execute(
      `SELECT title, day_of_week, start_time,
              end_time, location
       FROM timetable
       WHERE student_id = ?
       ORDER BY day_of_week, start_time`,
      [studentId]
    );

    const ai = await getGeminiAI();

    const prompt = `
You are an intelligent student study planner.

Create a realistic personalized study plan using the student's actual data.

Selected subjects:
${JSON.stringify(selectedSubjectNames)}

Daily available study time in minutes:
${dailyMinutes}

Student tasks:
${JSON.stringify(tasks)}

Student class timetable:
${JSON.stringify(timetable)}

Instructions:
1. Prioritize pending tasks with closer due dates.
2. Consider task priority and duration.
3. Do not schedule study during class timings.
4. Divide daily study time realistically.
5. Include breaks.
6. Do not invent assignments or subjects.
7. Only use the selected subjects provided above.
8. Return JSON only, using this structure:

{
  "plan": [
    {
      "subject": "Subject name",
      "task": "Study activity",
      "duration": 30,
      "day": "Monday",
      "priority": "High"
    }
  ],
  "advice": "Short personalized study advice"
}

Ensure total daily study time does not exceed the student's available minutes.
`;

    let result: any = null;

    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        result = await ai.models.generateContent({
          model: "gemini-3.5-flash",
          contents: prompt,
          config: {
            responseMimeType: "application/json"
          }
        });

        break;
      } catch (error: any) {
        if (
          error?.status !== 503 &&
          error?.status !== 429
        ) {
          throw error;
        }

        if (attempt === 2) {
          throw error;
        }

        const delay = 2000 * Math.pow(2, attempt);

        console.log(
          `Gemini retrying in ${delay / 1000} seconds...`
        );

        await new Promise(resolve => setTimeout(resolve, delay));
      }
    }

    const generatedText = result?.text;

    if (!generatedText) {
      throw new Error("Gemini returned an empty response");
    }

    const generatedPlan = JSON.parse(generatedText);

    await pool.execute(
      `INSERT INTO ai_study_plans
       (student_id, selected_subjects, daily_minutes,
        plan_json, completed_items)
       VALUES (?, ?, ?, ?, ?)
       ON DUPLICATE KEY UPDATE
         selected_subjects = VALUES(selected_subjects),
         daily_minutes = VALUES(daily_minutes),
         plan_json = VALUES(plan_json),
         completed_items = VALUES(completed_items),
         updated_at = CURRENT_TIMESTAMP`,
      [
        studentId,
        JSON.stringify(selectedSubjectNames),
        dailyMinutes,
        JSON.stringify(generatedPlan),
        JSON.stringify([])
      ]
    );

    res.json({
      message: "AI study plan generated successfully",
      studyPlan: generatedPlan
    });

  } catch (error) {
    console.error("Generate AI study plan error:", error);

    res.status(500).json({
      message: "Failed to generate AI study plan"
    });
  }
});


// UPDATE STUDENT PASSWORD API
app.put("/update-password/:studentId", async (req, res) => {
  try {
    const studentId = Number(req.params.studentId);
    const { oldPassword, newPassword } = req.body;

    if (!Number.isInteger(studentId) || studentId <= 0) {
      return res.status(400).json({
        message: "Invalid student ID"
      });
    }

    if (
      !oldPassword ||
      !newPassword ||
      String(newPassword).length < 6
    ) {
      return res.status(400).json({
        message: "Current password and a new password of at least 6 characters are required"
      });
    }

    const [rows]: any = await pool.execute(
      "SELECT password_hash FROM students WHERE id = ?",
      [studentId]
    );

    if (rows.length === 0) {
      return res.status(404).json({
        message: "Student not found"
      });
    }

    const matches = await bcrypt.compare(
      String(oldPassword),
      rows[0].password_hash
    );

    if (!matches) {
      return res.status(401).json({
        message: "Current password is incorrect"
      });
    }

    const passwordHash = await bcrypt.hash(
      String(newPassword),
      10
    );

    await pool.execute(
      "UPDATE students SET password_hash = ? WHERE id = ?",
      [passwordHash, studentId]
    );

    res.json({
      message: "Password updated successfully"
    });

  } catch (error) {
    console.error("Update password error:", error);

    res.status(500).json({
      message: "Failed to update password"
    });
  }
});

// Start server
const PORT = Number(process.env.PORT || 3000);
// Admin Login API
app.post("/admin/login", async (req, res) => {
  try {
    const { email, password } = req.body;

    if (!email || !password) {
      return res.status(400).json({
        message: "Email and password are required"
      });
    }

    const adminEmail = process.env.ADMIN_EMAIL;
    const adminPasswordHash = process.env.ADMIN_PASSWORD_HASH;
    const jwtSecret = process.env.JWT_SECRET;

    if (!adminEmail || !adminPasswordHash || !jwtSecret) {
      return res.status(500).json({
        message: "Admin configuration is missing"
      });
    }

    if (email !== adminEmail) {
      return res.status(401).json({
        message: "Invalid email or password"
      });
    }

    const passwordMatch = await bcrypt.compare(
      password,
      adminPasswordHash
    );

    if (!passwordMatch) {
      return res.status(401).json({
        message: "Invalid email or password"
      });
    }

    const token = jwt.sign(
      {
        email: adminEmail,
        role: "admin"
      },
      jwtSecret,
      {
        expiresIn: "8h"
      }
    );

    res.json({
      message: "Admin login successful",
      token
    });

  } catch (error) {
    console.error("Admin login error:", error);

    res.status(500).json({
      message: "Admin login failed"
    });
  }
});

// Admin Authentication Middleware
function verifyAdmin(req: express.Request, res: express.Response, next: express.NextFunction) {
  try {
    const authHeader = req.headers.authorization;
    const token = authHeader?.startsWith("Bearer ")
      ? authHeader.substring(7)
      : null;

    const jwtSecret = process.env.JWT_SECRET;

    if (!token || !jwtSecret) {
      return res.status(401).json({
        message: "Unauthorized: Admin login required"
      });
    }

    const decoded = jwt.verify(token, jwtSecret);

    if (typeof decoded === "string" || decoded.role !== "admin") {
      return res.status(403).json({
        message: "Access denied"
      });
    }

    next();
  } catch {
    return res.status(401).json({
      message: "Invalid or expired admin token"
    });
  }
}


// Admin Dashboard Statistics
app.get("/admin/dashboard", verifyAdmin, async (req, res) => {
  try {
    const [
      studentRows,
      taskRows,
      subjectRows,
      aiPlanRows
    ]: any = await Promise.all([
      pool.query("SELECT COUNT(*) AS total FROM students"),
      pool.query("SELECT COUNT(*) AS total FROM study_tasks"),
      pool.query("SELECT COUNT(*) AS total FROM subjects"),
      pool.query("SELECT COUNT(*) AS total FROM ai_study_plans")
    ]);

    res.json({
      totalStudents: Number(studentRows[0][0].total),
      totalTasks: Number(taskRows[0][0].total),
      totalSubjects: Number(subjectRows[0][0].total),
      totalAIPlans: Number(aiPlanRows[0][0].total)
    });

  } catch (error) {
    console.error("Admin dashboard error:", error);

    res.status(500).json({
      message: "Unable to load dashboard statistics"
    });
  }
});


// Admin Students List
app.get("/admin/students", verifyAdmin, async (req, res) => {
  try {
    const [students]: any = await pool.query(`
      SELECT id, full_name, email, sap_id, semester, created_at
      FROM students
      ORDER BY created_at DESC
    `);

    res.json({
      students
    });
  } catch (error) {
    console.error("Admin students error:", error);

    res.status(500).json({
      message: "Unable to fetch students"
    });
  }
});

// Admin: Get All Student Tasks
app.get("/admin/tasks", verifyAdmin, async (req, res) => {
  try {
    const [tasks]: any = await pool.query(`
      SELECT
        t.id,
        t.student_id,
        s.full_name AS student_name,
        t.title,
        t.description,
        t.due_date,
        t.duration_minutes,
        t.priority,
        t.status,
        sub.subject_name,
        t.created_at
      FROM study_tasks t
      LEFT JOIN students s ON t.student_id = s.id
      LEFT JOIN subjects sub ON t.subject_id = sub.id
      ORDER BY t.created_at DESC
    `);

    res.json({ tasks });

  } catch (error) {
    console.error("Admin tasks error:", error);

    res.status(500).json({
      message: "Unable to load student tasks"
    });
  }
});
app.use("/admin", adminRoutes);

if (!process.env.VERCEL) {
  app.listen(PORT, "0.0.0.0", () => {
    console.log(`Study Time API running on port ${PORT}`);
  });
}

export default app;