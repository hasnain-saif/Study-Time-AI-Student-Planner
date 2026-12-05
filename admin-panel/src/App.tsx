
import { useEffect, useState } from "react";
import "./App.css";

const API_BASE = "https://study-time-ai-student-planner-theta.vercel.app";

type Student = {
  id: number;
  full_name: string;
  email: string;
  sap_id: string | null;
  semester: string | null;
  created_at: string;
};

type Task = {
  id: number;
  student_id: number;
  student_name: string;
  title: string;
  description: string;
  due_date: string;
  duration_minutes: number;
  priority: string;
  status: string;
  subject_id: number | null;
  subject_name: string | null;
};

type Subject = {
  id: number;
  student_id: number;
  student_name: string;
  subject_name: string;
  color: string;
};

type TimetableEntry = {
  id: number;
  student_id: number;
  student_name: string;
  subject_id: number | null;
  subject_name: string | null;
  title: string;
  day_of_week: number;
  start_time: string;
  end_time: string;
  location: string | null;
};

type AIPlan = {
  student_id: number;
  student_name: string;
  email: string;
  selected_subjects: unknown;
  daily_minutes: number;
  plan_json: unknown;
  completed_items: unknown;
  updated_at: string;
};

type Stats = {
  totalStudents: number;
  totalTasks: number;
  totalSubjects: number;
  totalAIPlans: number;
};

type Page =
  | "Dashboard"
  | "Students"
  | "Tasks"
  | "Subjects"
  | "Timetable"
  | "AI Study Plans";

function App() {
  const [token, setToken] = useState(localStorage.getItem("adminToken") || "");
  const [email, setEmail] = useState("admin@studytime.com");
  const [password, setPassword] = useState("");
  const [page, setPage] = useState<Page>("Dashboard");
  const [loading, setLoading] = useState(false);
  const [message, setMessage] = useState("");

  const [stats, setStats] = useState<Stats>({
    totalStudents: 0,
    totalTasks: 0,
    totalSubjects: 0,
    totalAIPlans: 0,
  });

  const [students, setStudents] = useState<Student[]>([]);
  const [tasks, setTasks] = useState<Task[]>([]);
  const [subjects, setSubjects] = useState<Subject[]>([]);
  const [timetable, setTimetable] = useState<TimetableEntry[]>([]);
  const [plans, setPlans] = useState<AIPlan[]>([]);

  async function api(path: string, options: RequestInit = {}) {
    const response = await fetch(`${API_BASE}${path}`, {
      ...options,
      headers: {
        "Content-Type": "application/json",
        Authorization: `Bearer ${token}`,
        ...options.headers,
      },
    });

    const data = await response.json().catch(() => ({}));

    if (!response.ok) {
      if (response.status === 401 || response.status === 403) {
        logout();
      }
      throw new Error(data.message || "Request failed");
    }

    return data;
  }

  function logout() {
    localStorage.removeItem("adminToken");
    setToken("");
    setPassword("");
  }

  async function login(e: React.FormEvent) {
    e.preventDefault();
    setLoading(true);
    setMessage("");

    try {
      const response = await fetch(`${API_BASE}/admin/login`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email, password }),
      });

      const data = await response.json();

      if (!response.ok) {
        throw new Error(data.message || "Login failed");
      }

      localStorage.setItem("adminToken", data.token);
      setToken(data.token);
      setMessage("Login successful");
    } catch (error) {
      setMessage(error instanceof Error ? error.message : "Login failed");
    } finally {
      setLoading(false);
    }
  }

  async function loadData() {
    if (!token) return;

    setLoading(true);
    setMessage("");

    try {
      const results = await Promise.all([
        api("/admin/dashboard"),
        api("/admin/students"),
        api("/admin/tasks"),
        api("/admin/subjects"),
        api("/admin/timetable"),
        api("/admin/ai-study-plans"),
      ]);

      setStats(results[0]);
      setStudents(results[1].students || []);
      setTasks(results[2].tasks || []);
      setSubjects(results[3].subjects || []);
      setTimetable(results[4].entries || []);
      setPlans(results[5].plans || []);
    } catch (error) {
      setMessage(error instanceof Error ? error.message : "Unable to load data");
    } finally {
      setLoading(false);
    }
  }

  useEffect(() => {
    if (token) loadData();
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [token]);

  async function saveRecord(path: string, method: string, body: unknown) {
    try {
      await api(path, {
        method,
        body: JSON.stringify(body),
      });
      setMessage("Operation completed successfully");
      await loadData();
    } catch (error) {
      setMessage(error instanceof Error ? error.message : "Operation failed");
    }
  }

  async function deleteRecord(path: string) {
    if (!window.confirm("Are you sure you want to delete this record?")) return;

    try {
      await api(path, { method: "DELETE" });
      setMessage("Record deleted successfully");
      await loadData();
    } catch (error) {
      setMessage(error instanceof Error ? error.message : "Delete failed");
    }
  }

  function ask(label: string, current = "") {
    const value = window.prompt(label, current);
    return value === null ? null : value.trim();
  }

  function addTask() {
    const student_id = ask("Enter Student ID");
    if (!student_id) return;
    const title = ask("Enter task title");
    if (!title) return;
    const due_date = ask("Enter due date (YYYY-MM-DD HH:MM:SS)");
    if (!due_date) return;
    const subject_id = ask("Enter Subject ID (leave empty for no subject)");
    const description = ask("Enter description") || "";
    const duration = ask("Duration in minutes", "30");
    const priority = ask("Priority: Low, Medium or High", "Medium");
    const status = ask("Status: Pending or Completed", "Pending");

    saveRecord("/admin/tasks", "POST", {
      student_id: Number(student_id),
      subject_id: subject_id ? Number(subject_id) : null,
      title,
      due_date,
      description,
      duration_minutes: Number(duration || 30),
      priority: priority || "Medium",
      status: status || "Pending",
    });
  }

  function editTask(task: Task) {
    const title = ask("Task title", task.title);
    if (!title) return;
    const due_date = ask("Due date (YYYY-MM-DD HH:MM:SS)", task.due_date);
    if (!due_date) return;
    const description = ask("Description", task.description || "");
    if (description === null) return;
    const subject_id = ask(
      "Subject ID (empty for none)",
      task.subject_id ? String(task.subject_id) : ""
    );
    if (subject_id === null) return;
    const duration = ask("Duration in minutes", String(task.duration_minutes));
    if (duration === null) return;
    const priority = ask("Priority: Low, Medium or High", task.priority);
    if (!priority) return;
    const status = ask("Status: Pending or Completed", task.status);
    if (!status) return;

    saveRecord(`/admin/tasks/${task.id}`, "PUT", {
      student_id: task.student_id,
      subject_id: subject_id ? Number(subject_id) : null,
      title,
      description,
      due_date,
      duration_minutes: Number(duration || 30),
      priority,
      status,
    });
  }

  function addSubject() {
    const student_id = ask("Enter Student ID");
    if (!student_id) return;
    const subject_name = ask("Enter subject name");
    if (!subject_name) return;
    const color = ask("Enter subject color", "blue") || "blue";

    saveRecord("/admin/subjects", "POST", {
      student_id: Number(student_id),
      subject_name,
      color,
    });
  }

  function editSubject(subject: Subject) {
    const student_id = ask("Student ID", String(subject.student_id));
    if (!student_id) return;
    const subject_name = ask("Subject name", subject.subject_name);
    if (!subject_name) return;
    const color = ask("Color", subject.color || "blue");
    if (color === null) return;

    saveRecord(`/admin/subjects/${subject.id}`, "PUT", {
      student_id: Number(student_id),
      subject_name,
      color,
    });
  }

  function addTimetable() {
    const student_id = ask("Enter Student ID");
    if (!student_id) return;
    const title = ask("Enter timetable title");
    if (!title) return;
    const day = ask("Day number (1 = Monday, 7 = Sunday)");
    if (day === null || day === "") return;
    const start_time = ask("Start time (HH:MM:SS)");
    if (!start_time) return;
    const end_time = ask("End time (HH:MM:SS)");
    if (!end_time) return;
    const subject_id = ask("Subject ID (leave empty for none)");
    const location = ask("Location") || "";

    saveRecord("/admin/timetable", "POST", {
      student_id: Number(student_id),
      subject_id: subject_id ? Number(subject_id) : null,
      title,
      day_of_week: Number(day),
      start_time,
      end_time,
      location,
    });
  }

  function editTimetable(entry: TimetableEntry) {
    const student_id = ask("Student ID", String(entry.student_id));
    if (!student_id) return;
    const title = ask("Title", entry.title);
    if (!title) return;
    const day = ask("Day number (1 = Monday, 7 = Sunday)", String(entry.day_of_week));
    if (day === null || day === "") return;
    const start_time = ask("Start time (HH:MM:SS)", entry.start_time);
    if (!start_time) return;
    const end_time = ask("End time (HH:MM:SS)", entry.end_time);
    if (!end_time) return;
    const subject_id = ask(
      "Subject ID (empty for none)",
      entry.subject_id ? String(entry.subject_id) : ""
    );
    if (subject_id === null) return;
    const location = ask("Location", entry.location || "");
    if (location === null) return;

    saveRecord(`/admin/timetable/${entry.id}`, "PUT", {
      student_id: Number(student_id),
      subject_id: subject_id ? Number(subject_id) : null,
      title,
      day_of_week: Number(day),
      start_time,
      end_time,
      location,
    });
  }

  function formatDay(day: number) {
    return ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"][day] || `Day ${day}`;
  }

  if (!token) {
    return (
      <div className="login-page">
        <form className="login-card" onSubmit={login}>
          <h1>Study Time</h1>
          <p>Admin Panel Login</p>

          <label>Email</label>
          <input
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
            required
          />

          <label>Password</label>
          <input
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
            required
          />

          <button type="submit" disabled={loading}>
            {loading ? "Please wait..." : "Login"}
          </button>

          {message && <p className="message">{message}</p>}
        </form>
      </div>
    );
  }

  return (
    <div className="admin-layout">
      <aside className="sidebar">
        <h2>Study Time</h2>
        <p className="sidebar-subtitle">Admin Panel</p>

        {(
          ["Dashboard", "Students", "Tasks", "Subjects", "Timetable", "AI Study Plans"] as Page[]
        ).map((item) => (
          <button
            key={item}
            className={page === item ? "nav-button active" : "nav-button"}
            onClick={() => setPage(item)}
          >
            {item}
          </button>
        ))}

        <button className="logout-button" onClick={logout}>
          Logout
        </button>
      </aside>

      <main className="main-content">
        <header className="topbar">
          <div>
            <h1>{page}</h1>
            <p>Study Time Administration</p>
          </div>
          <button className="refresh-button" onClick={loadData}>
            Refresh Data
          </button>
        </header>

        {message && <div className="message-box">{message}</div>}
        {loading && <p>Loading data...</p>}

        {page === "Dashboard" && (
          <>
            <div className="stats-grid">
              <div className="stat-card">
                <p>Total Students</p>
                <h2>{stats.totalStudents}</h2>
                <span>Registered students</span>
              </div>
              <div className="stat-card">
                <p>Total Tasks</p>
                <h2>{stats.totalTasks}</h2>
                <span>Study tasks</span>
              </div>
              <div className="stat-card">
                <p>Total Subjects</p>
                <h2>{stats.totalSubjects}</h2>
                <span>Added subjects</span>
              </div>
              <div className="stat-card">
                <p>AI Study Plans</p>
                <h2>{stats.totalAIPlans}</h2>
                <span>Generated plans</span>
              </div>
            </div>

            <section className="content-card">
              <h2>Recent Students</h2>
              <div className="table-wrap">
                <table>
                  <thead>
                    <tr>
                      <th>ID</th>
                      <th>Name</th>
                      <th>Email</th>
                      <th>SAP ID</th>
                    </tr>
                  </thead>
                  <tbody>
                    {students.slice(0, 5).map((student) => (
                      <tr key={student.id}>
                        <td>{student.id}</td>
                        <td>{student.full_name}</td>
                        <td>{student.email}</td>
                        <td>{student.sap_id || "-"}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </section>
          </>
        )}

        {page === "Students" && (
          <section className="content-card">
            <h2>Registered Students ({students.length})</h2>
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>ID</th>
                    <th>Name</th>
                    <th>Email</th>
                    <th>SAP ID</th>
                    <th>Semester</th>
                    <th>Created</th>
                  </tr>
                </thead>
                <tbody>
                  {students.map((student) => (
                    <tr key={student.id}>
                      <td>{student.id}</td>
                      <td>{student.full_name}</td>
                      <td>{student.email}</td>
                      <td>{student.sap_id || "-"}</td>
                      <td>{student.semester || "-"}</td>
                      <td>{student.created_at ? new Date(student.created_at).toLocaleDateString() : "-"}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        )}

        {page === "Tasks" && (
          <section className="content-card">
            <div className="section-heading">
              <h2>All Tasks ({tasks.length})</h2>
              <button onClick={addTask}>+ Add Task</button>
            </div>
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>ID</th><th>Student</th><th>Task</th><th>Subject</th>
                    <th>Due Date</th><th>Priority</th><th>Status</th><th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {tasks.map((task) => (
                    <tr key={task.id}>
                      <td>{task.id}</td>
                      <td>{task.student_name || task.student_id}</td>
                      <td>{task.title}</td>
                      <td>{task.subject_name || "-"}</td>
                      <td>{task.due_date ? new Date(task.due_date).toLocaleString() : "-"}</td>
                      <td>{task.priority}</td>
                      <td>{task.status}</td>
                      <td className="actions">
                        <button onClick={() => editTask(task)}>Edit</button>
                        <button className="delete" onClick={() => deleteRecord(`/admin/tasks/${task.id}`)}>Delete</button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        )}

        {page === "Subjects" && (
          <section className="content-card">
            <div className="section-heading">
              <h2>All Subjects ({subjects.length})</h2>
              <button onClick={addSubject}>+ Add Subject</button>
            </div>
            <div className="table-wrap">
              <table>
                <thead>
                  <tr><th>ID</th><th>Student</th><th>Subject</th><th>Color</th><th>Actions</th></tr>
                </thead>
                <tbody>
                  {subjects.map((subject) => (
                    <tr key={subject.id}>
                      <td>{subject.id}</td>
                      <td>{subject.student_name || subject.student_id}</td>
                      <td>{subject.subject_name}</td>
                      <td>{subject.color}</td>
                      <td className="actions">
                        <button onClick={() => editSubject(subject)}>Edit</button>
                        <button className="delete" onClick={() => deleteRecord(`/admin/subjects/${subject.id}`)}>Delete</button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        )}

        {page === "Timetable" && (
          <section className="content-card">
            <div className="section-heading">
              <h2>Timetable ({timetable.length})</h2>
              <button onClick={addTimetable}>+ Add Entry</button>
            </div>
            <div className="table-wrap">
              <table>
                <thead>
                  <tr>
                    <th>ID</th><th>Student</th><th>Title</th><th>Subject</th>
                    <th>Day</th><th>Start</th><th>End</th><th>Location</th><th>Actions</th>
                  </tr>
                </thead>
                <tbody>
                  {timetable.map((entry) => (
                    <tr key={entry.id}>
                      <td>{entry.id}</td>
                      <td>{entry.student_name || entry.student_id}</td>
                      <td>{entry.title}</td>
                      <td>{entry.subject_name || "-"}</td>
                      <td>{formatDay(entry.day_of_week)}</td>
                      <td>{entry.start_time}</td>
                      <td>{entry.end_time}</td>
                      <td>{entry.location || "-"}</td>
                      <td className="actions">
                        <button onClick={() => editTimetable(entry)}>Edit</button>
                        <button className="delete" onClick={() => deleteRecord(`/admin/timetable/${entry.id}`)}>Delete</button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </section>
        )}

        {page === "AI Study Plans" && (
          <section className="content-card">
            <h2>AI Study Plans ({plans.length})</h2>
            {plans.map((plan) => (
              <details className="plan-card" key={plan.student_id}>
                <summary>
                  {plan.student_name || `Student ${plan.student_id}`}
                  {" — "}
                  {plan.daily_minutes} minutes per day
                </summary>
                <p><strong>Email:</strong> {plan.email || "-"}</p>
                <p><strong>Selected Subjects:</strong></p>
                <pre>{JSON.stringify(plan.selected_subjects, null, 2)}</pre>
                <p><strong>Generated Plan:</strong></p>
                <pre>{JSON.stringify(plan.plan_json, null, 2)}</pre>
                <p><strong>Completed Items:</strong></p>
                <pre>{JSON.stringify(plan.completed_items, null, 2)}</pre>
                <p><strong>Last Updated:</strong> {plan.updated_at ? new Date(plan.updated_at).toLocaleString() : "-"}</p>
              </details>
            ))}
            {plans.length === 0 && <p>No AI study plans found.</p>}
          </section>
        )}
      </main>
    </div>
  );
}

export default App;
