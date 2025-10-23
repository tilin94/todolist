import os, time, random, sqlite3, json
from typing import Optional, Any, Dict, List
from fastapi import FastAPI, Depends, HTTPException, Request, Response, status
from pydantic import BaseModel, Field

DB_PATH = os.getenv("DB_PATH", "app.db")
DEFAULT_ERROR_RATE = float(os.getenv("ERROR_RATE", "0.0"))   # keep 0.0 so tests pass
DEFAULT_MAX_DELAY = float(os.getenv("MAX_DELAY_SEC", "0"))   # optional latency

app = FastAPI(title="TodoList API (low-boilerplate)", version="1.0.0")

# ---------------- DB helpers ----------------
def get_conn():
    conn = sqlite3.connect(DB_PATH)
    conn.row_factory = sqlite3.Row
    # Enforce FKs
    conn.execute("PRAGMA foreign_keys = ON;")
    return conn

def init_db():
    conn = get_conn()
    try:
        conn.execute("""
        CREATE TABLE IF NOT EXISTS todolists (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          name TEXT NOT NULL,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
        );
        """)
        conn.execute("""
        CREATE TABLE IF NOT EXISTS todoitems (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          todo_list_id INTEGER NOT NULL,
          description TEXT NOT NULL,
          completed INTEGER NOT NULL DEFAULT 0,
          created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          updated_at DATETIME DEFAULT CURRENT_TIMESTAMP,
          FOREIGN KEY(todo_list_id) REFERENCES todolists(id) ON DELETE CASCADE
        );
        """)
        conn.execute("CREATE INDEX IF NOT EXISTS idx_todoitems_list ON todoitems(todo_list_id)")
        conn.commit()
    finally:
        conn.close()

@app.on_event("startup")
def startup():
    init_db()

# ---------------- Schemas ----------------
class TodoListIn(BaseModel):
    name: str = Field(..., min_length=1)

class TodoListOut(TodoListIn):
    id: int
    created_at: str
    updated_at: str

class TodoItemIn(BaseModel):
    description: str = Field(..., min_length=1)
    completed: bool = False

class TodoItemOut(TodoItemIn):
    id: int
    todo_list_id: int
    created_at: str
    updated_at: str

# ---------------- Error injection (optional) ----------------
ERROR_KINDS = ("429", "500", "503", "timeout")

async def maybe_inject_error(request: Request):
    rate_str = request.headers.get("X-Error-Rate") or request.query_params.get("err")
    try:
        rate = float(rate_str) if rate_str is not None else DEFAULT_ERROR_RATE
    except ValueError:
        rate = DEFAULT_ERROR_RATE

    max_delay_str = request.headers.get("X-Max-Delay")
    try:
        max_delay = float(max_delay_str) if max_delay_str else DEFAULT_MAX_DELAY
    except ValueError:
        max_delay = DEFAULT_MAX_DELAY
    if max_delay > 0:
        time.sleep(random.uniform(0, max_delay))

    if rate <= 0 or random.random() > rate:
        return

    forced_kind = request.headers.get("X-Error-Kind")
    kind = forced_kind if forced_kind in ERROR_KINDS else random.choice(ERROR_KINDS)

    if kind == "timeout":
        time.sleep(3.0)
        return
    if kind == "429":
        raise HTTPException(status_code=status.HTTP_429_TOO_MANY_REQUESTS, detail="Injected 429")
    if kind == "503":
        raise HTTPException(status_code=status.HTTP_503_SERVICE_UNAVAILABLE, detail="Injected 503")
    raise HTTPException(status_code=status.HTTP_500_INTERNAL_SERVER_ERROR, detail="Injected 500")

# ---------------- Utilities ----------------
def row_to_todolist(row: sqlite3.Row) -> TodoListOut:
    return TodoListOut(
        id=row["id"],
        name=row["name"],
        created_at=row["created_at"],
        updated_at=row["updated_at"],
    )

def row_to_todoitem(row: sqlite3.Row) -> TodoItemOut:
    return TodoItemOut(
        id=row["id"],
        todo_list_id=row["todo_list_id"],
        description=row["description"],
        completed=bool(row["completed"]),
        created_at=row["created_at"],
        updated_at=row["updated_at"],
    )

# ---------------- Routes (base /api) ----------------
@app.get("/api/health")
def health():
    return {"ok": True}

@app.get("/api/__error_rate")
def get_error_info():
    return {
        "default_error_rate_env": DEFAULT_ERROR_RATE,
        "default_max_delay_sec_env": DEFAULT_MAX_DELAY,
        "override_per_request": {
            "query": "?err=0.25",
            "headers": {
                "X-Error-Rate": "0.25",
                "X-Error-Kind": "429|500|503|timeout",
                "X-Max-Delay": "1.5"
            }
        }
    }

# ----- TodoLists -----
@app.post("/api/todolists", response_model=TodoListOut, dependencies=[Depends(maybe_inject_error)])
def create_todolist(payload: TodoListIn):
    conn = get_conn()
    try:
        cur = conn.execute("INSERT INTO todolists(name) VALUES (?)", (payload.name,))
        new_id = cur.lastrowid
        row = conn.execute("SELECT * FROM todolists WHERE id = ?", (new_id,)).fetchone()
        return row_to_todolist(row)
    finally:
        conn.commit()
        conn.close()

@app.get("/api/todolists", response_model=List[TodoListOut], dependencies=[Depends(maybe_inject_error)])
def list_todolists():
    conn = get_conn()
    try:
        rows = conn.execute("SELECT * FROM todolists ORDER BY id DESC").fetchall()
        return [row_to_todolist(r) for r in rows]
    finally:
        conn.close()

@app.put("/api/todolists/{todo_list_id}", response_model=TodoListOut, dependencies=[Depends(maybe_inject_error)])
def update_todolist(todo_list_id: int, payload: TodoListIn):
    conn = get_conn()
    try:
        cur = conn.execute(
            "UPDATE todolists SET name = ?, updated_at = CURRENT_TIMESTAMP WHERE id = ?",
            (payload.name, todo_list_id),
        )
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Not found")
        row = conn.execute("SELECT * FROM todolists WHERE id = ?", (todo_list_id,)).fetchone()
        return row_to_todolist(row)
    finally:
        conn.commit()
        conn.close()

@app.delete("/api/todolists/{todo_list_id}", dependencies=[Depends(maybe_inject_error)])
def delete_todolist(todo_list_id: int):
    conn = get_conn()
    try:
        cur = conn.execute("DELETE FROM todolists WHERE id = ?", (todo_list_id,))
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Not found")
        # Return 204 to satisfy Hurl (allows 200 or 204)
        return Response(status_code=204)
    finally:
        conn.commit()
        conn.close()

# ----- TodoItems (nested) -----
@app.post(
    "/api/todolists/{todo_list_id}/todoitems",
    response_model=TodoItemOut,
    dependencies=[Depends(maybe_inject_error)],
)
def create_todoitem(todo_list_id: int, payload: TodoItemIn):
    conn = get_conn()
    try:
        # Ensure list exists
        parent = conn.execute("SELECT id FROM todolists WHERE id = ?", (todo_list_id,)).fetchone()
        if not parent:
            raise HTTPException(status_code=404, detail="TodoList not found")

        cur = conn.execute(
            "INSERT INTO todoitems(todo_list_id, description, completed) VALUES (?, ?, ?)",
            (todo_list_id, payload.description, 1 if payload.completed else 0),
        )
        new_id = cur.lastrowid
        row = conn.execute("SELECT * FROM todoitems WHERE id = ?", (new_id,)).fetchone()
        return row_to_todoitem(row)
    finally:
        conn.commit()
        conn.close()

@app.get(
    "/api/todolists/{todo_list_id}/todoitems",
    response_model=List[TodoItemOut],
    dependencies=[Depends(maybe_inject_error)],
)
def list_todoitems(todo_list_id: int):
    conn = get_conn()
    try:
        rows = conn.execute(
            "SELECT * FROM todoitems WHERE todo_list_id = ? ORDER BY id DESC",
            (todo_list_id,),
        ).fetchall()
        return [row_to_todoitem(r) for r in rows]
    finally:
        conn.close()

@app.put(
    "/api/todolists/{todo_list_id}/todoitems/{todo_list_item_id}",
    response_model=TodoItemOut,
    dependencies=[Depends(maybe_inject_error)],
)
def update_todoitem(todo_list_id: int, todo_list_item_id: int, payload: TodoItemIn):
    conn = get_conn()
    try:
        cur = conn.execute(
            """
            UPDATE todoitems
               SET description = ?, completed = ?, updated_at = CURRENT_TIMESTAMP
             WHERE id = ? AND todo_list_id = ?
            """,
            (payload.description, 1 if payload.completed else 0, todo_list_item_id, todo_list_id),
        )
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Not found")
        row = conn.execute(
            "SELECT * FROM todoitems WHERE id = ? AND todo_list_id = ?",
            (todo_list_item_id, todo_list_id),
        ).fetchone()
        return row_to_todoitem(row)
    finally:
        conn.commit()
        conn.close()

@app.delete(
    "/api/todolists/{todo_list_id}/todoitems/{todo_list_item_id}",
    dependencies=[Depends(maybe_inject_error)],
)
def delete_todoitem(todo_list_id: int, todo_list_item_id: int):
    conn = get_conn()
    try:
        cur = conn.execute(
            "DELETE FROM todoitems WHERE id = ? AND todo_list_id = ?",
            (todo_list_item_id, todo_list_id),
        )
        if cur.rowcount == 0:
            raise HTTPException(status_code=404, detail="Not found")
        # Return 204 to satisfy Hurl (allows 200 or 204)
        return Response(status_code=204)
    finally:
        conn.commit()
        conn.close()
