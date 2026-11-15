
import express from "express";
import cors from "cors";
import dotenv from "dotenv";
import bcrypt from "bcryptjs";
import pool from "./config/database";

dotenv.config();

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
      "INSERT INTO students (full_name, email, password_hash) VALUES (?, ?, ?)",
      [full_name, email, hashedPassword]
    );

    res.status(201).json({
      message: "Student registered successfully!",
      student: {
        id: result.insertId,
        full_name,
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
      "SELECT id, full_name, email, password_hash FROM students WHERE email = ?",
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

// Start server
const PORT = Number(process.env.PORT || 3000);

app.listen(PORT, () => {
  console.log(`Study Time API running at http://localhost:${PORT}`);
});
