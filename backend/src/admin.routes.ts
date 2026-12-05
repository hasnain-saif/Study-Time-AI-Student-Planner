import express from "express";
import jwt from "jsonwebtoken";
import pool from "./config/database";

const router = express.Router();

function verifyAdmin(
  req: express.Request,
  res: express.Response,
  next: express.NextFunction
) {
  try {
    const header = req.headers.authorization;
    const token = header?.startsWith("Bearer ")
      ? header.substring(7)
      : null;

    const secret = process.env.JWT_SECRET;

    if (!token || !secret) {
      return res.status(401).json({ message: "Admin login required" });
    }

    const decoded = jwt.verify(token, secret);

    if (typeof decoded === "string" || decoded.role !== "admin") {
      return res.status(403).json({ message: "Access denied" });
    }

    next();
  } catch {
    return res.status(401).json({ message: "Invalid or expired admin token" });
  }
}

router.use(verifyAdmin);

// SUBJECTS: GET
router.get("/subjects", async (_req, res) => {
  try {
    const [subjects]: any = await pool.query(`
      SELECT sub.id, sub.student_id, s.full_name AS student_name,
             sub.subject_name, sub.color, sub.created_at
      FROM subjects sub
      LEFT JOIN students s ON s.id = sub.student_id
      ORDER BY sub.id DESC
    `);

    res.json({ subjects });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to load subjects" });
  }
});

// SUBJECTS: ADD
router.post("/subjects", async (req, res) => {
  try {
    const { student_id, subject_name, color } = req.body;

    if (!student_id || !subject_name?.trim()) {
      return res.status(400).json({
        message: "Student and subject name are required"
      });
    }

    const [result]: any = await pool.query(
      `INSERT INTO subjects (student_id, subject_name, color)
       VALUES (?, ?, ?)`,
      [student_id, subject_name.trim(), color || "blue"]
    );

    res.status(201).json({
      message: "Subject added successfully",
      id: result.insertId
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to add subject" });
  }
});

// SUBJECTS: EDIT
router.put("/subjects/:id", async (req, res) => {
  try {
    const { student_id, subject_name, color } = req.body;

    if (!student_id || !subject_name?.trim()) {
      return res.status(400).json({ message: "Required fields are missing" });
    }

    await pool.query(
      `UPDATE subjects
       SET student_id = ?, subject_name = ?, color = ?
       WHERE id = ?`,
      [student_id, subject_name.trim(), color || "blue", req.params.id]
    );

    res.json({ message: "Subject updated successfully" });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to update subject" });
  }
});

// SUBJECTS: DELETE
router.delete("/subjects/:id", async (req, res) => {
  try {
    // Keep existing tasks/timetable safe when a subject is deleted.
    await pool.query(
      "UPDATE study_tasks SET subject_id = NULL WHERE subject_id = ?",
      [req.params.id]
    );

    await pool.query(
      "UPDATE timetable SET subject_id = NULL WHERE subject_id = ?",
      [req.params.id]
    );

    await pool.query("DELETE FROM subjects WHERE id = ?", [req.params.id]);

    res.json({ message: "Subject deleted successfully" });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to delete subject" });
  }
});

// TASKS: ADD
router.post("/tasks", async (req, res) => {
  try {
    const {
      student_id, subject_id, title, description, due_date,
      duration_minutes, priority, status
    } = req.body;

    if (!student_id || !title?.trim() || !due_date) {
      return res.status(400).json({
        message: "Student, title and due date are required"
      });
    }

    const [result]: any = await pool.query(
      `INSERT INTO study_tasks
       (student_id, subject_id, title, description, due_date,
        duration_minutes, priority, status)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
      [
        student_id,
        subject_id || null,
        title.trim(),
        description || "",
        due_date,
        duration_minutes || 30,
        priority || "Medium",
        status || "Pending"
      ]
    );

    res.status(201).json({
      message: "Task added successfully",
      id: result.insertId
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to add task" });
  }
});

// TASKS: EDIT
router.put("/tasks/:id", async (req, res) => {
  try {
    const {
      student_id, subject_id, title, description, due_date,
      duration_minutes, priority, status
    } = req.body;

    if (!student_id || !title?.trim() || !due_date) {
      return res.status(400).json({ message: "Required fields are missing" });
    }

    await pool.query(
      `UPDATE study_tasks
       SET student_id = ?, subject_id = ?, title = ?, description = ?,
           due_date = ?, duration_minutes = ?, priority = ?, status = ?
       WHERE id = ?`,
      [
        student_id,
        subject_id || null,
        title.trim(),
        description || "",
        due_date,
        duration_minutes || 30,
        priority || "Medium",
        status || "Pending",
        req.params.id
      ]
    );

    res.json({ message: "Task updated successfully" });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to update task" });
  }
});

// TASKS: DELETE
router.delete("/tasks/:id", async (req, res) => {
  try {
    await pool.query("DELETE FROM study_tasks WHERE id = ?", [req.params.id]);
    res.json({ message: "Task deleted successfully" });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to delete task" });
  }
});

// TIMETABLE: GET
router.get("/timetable", async (_req, res) => {
  try {
    const [entries]: any = await pool.query(`
      SELECT t.id, t.student_id, s.full_name AS student_name,
             t.subject_id, sub.subject_name, t.title, t.day_of_week,
             t.start_time, t.end_time, t.location, t.created_at
      FROM timetable t
      LEFT JOIN students s ON s.id = t.student_id
      LEFT JOIN subjects sub ON sub.id = t.subject_id
      ORDER BY t.day_of_week, t.start_time
    `);

    res.json({ entries });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to load timetable" });
  }
});

// TIMETABLE: ADD
router.post("/timetable", async (req, res) => {
  try {
    const {
      student_id, subject_id, title, day_of_week,
      start_time, end_time, location
    } = req.body;

    if (
      !student_id || !title?.trim() || day_of_week === undefined ||
      !start_time || !end_time
    ) {
      return res.status(400).json({ message: "Required fields are missing" });
    }

    const [result]: any = await pool.query(
      `INSERT INTO timetable
       (student_id, subject_id, title, day_of_week, start_time, end_time, location)
       VALUES (?, ?, ?, ?, ?, ?, ?)`,
      [
        student_id, subject_id || null, title.trim(),
        day_of_week, start_time, end_time, location || null
      ]
    );

    res.status(201).json({
      message: "Timetable entry added",
      id: result.insertId
    });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to add timetable entry" });
  }
});

// TIMETABLE: EDIT
router.put("/timetable/:id", async (req, res) => {
  try {
    const {
      student_id, subject_id, title, day_of_week,
      start_time, end_time, location
    } = req.body;

    if (
      !student_id || !title?.trim() || day_of_week === undefined ||
      !start_time || !end_time
    ) {
      return res.status(400).json({ message: "Required fields are missing" });
    }

    await pool.query(
      `UPDATE timetable
       SET student_id = ?, subject_id = ?, title = ?, day_of_week = ?,
           start_time = ?, end_time = ?, location = ?
       WHERE id = ?`,
      [
        student_id, subject_id || null, title.trim(), day_of_week,
        start_time, end_time, location || null, req.params.id
      ]
    );

    res.json({ message: "Timetable entry updated" });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to update timetable entry" });
  }
});

// TIMETABLE: DELETE
router.delete("/timetable/:id", async (req, res) => {
  try {
    await pool.query("DELETE FROM timetable WHERE id = ?", [req.params.id]);
    res.json({ message: "Timetable entry deleted" });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to delete timetable entry" });
  }
});

// AI STUDY PLANS: VIEW
router.get("/ai-study-plans", async (_req, res) => {
  try {
    const [plans]: any = await pool.query(`
      SELECT a.student_id, s.full_name AS student_name, s.email,
             a.selected_subjects, a.daily_minutes, a.plan_json,
             a.completed_items, a.updated_at
      FROM ai_study_plans a
      LEFT JOIN students s ON s.id = a.student_id
      ORDER BY a.updated_at DESC
    `);

    res.json({ plans });
  } catch (error) {
    console.error(error);
    res.status(500).json({ message: "Unable to load AI study plans" });
  }
});

export default router;