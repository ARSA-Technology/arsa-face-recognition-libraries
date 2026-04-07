"""
ARSA Face Recognition — Employee Attendance System Example

A simple attendance system that:
1. Registers employee faces
2. Recognizes employees at check-in
3. Logs attendance with timestamps

Usage:
    pip install arsa-face-recognition
    python main.py
"""

import os
import json
from datetime import datetime
from arsa_face_recognition import ARSAFaceClient, ARSAFaceError

# --- Configuration ---
API_KEY = os.getenv("ARSA_API_KEY", "your-api-key-here")
ATTENDANCE_LOG = "attendance_log.json"

client = ARSAFaceClient(API_KEY)


def load_attendance_log():
    if os.path.exists(ATTENDANCE_LOG):
        with open(ATTENDANCE_LOG, "r") as f:
            return json.load(f)
    return []


def save_attendance_log(log):
    with open(ATTENDANCE_LOG, "w") as f:
        json.dump(log, f, indent=2)


def register_employee(employee_id: str, photo_path: str):
    """Register a new employee's face."""
    try:
        result = client.register_face(employee_id, photo_path)
        print(f"Registered: {employee_id}")
        return True
    except ARSAFaceError as e:
        print(f"Registration failed: {e.message}")
        return False


def check_in(photo_path: str):
    """Recognize an employee and log their attendance."""
    try:
        result = client.recognize_face(photo_path)
        faces = result.get("faces", [])

        if not faces:
            print("No face detected.")
            return None

        face = faces[0]
        employee_id = face.get("recognition_uidresult", "unknown")
        confidence = face.get("recognition_confidence", 0)

        if employee_id == "unknown" or confidence < 0.5:
            print("Face not recognized. Please register first.")
            return None

        # Log attendance
        log = load_attendance_log()
        entry = {
            "employee_id": employee_id,
            "timestamp": datetime.now().isoformat(),
            "confidence": confidence,
        }
        log.append(entry)
        save_attendance_log(log)

        print(f"Check-in: {employee_id} (confidence: {confidence:.2f})")
        return entry

    except ARSAFaceError as e:
        print(f"Check-in failed: {e.message}")
        return None


def view_employees():
    """List all registered employees."""
    try:
        result = client.view_database()
        face_ids = result.get("face_ids", [])
        print(f"\nRegistered employees ({len(face_ids)}):")
        for fid in face_ids:
            print(f"  - {fid}")
        return face_ids
    except ARSAFaceError as e:
        print(f"Error: {e.message}")
        return []


def view_attendance():
    """Print today's attendance log."""
    log = load_attendance_log()
    today = datetime.now().date().isoformat()
    today_entries = [e for e in log if e["timestamp"].startswith(today)]

    print(f"\nAttendance for {today} ({len(today_entries)} check-ins):")
    for entry in today_entries:
        time_str = entry["timestamp"].split("T")[1][:8]
        print(f"  {time_str} — {entry['employee_id']} (conf: {entry['confidence']:.2f})")


# --- Main ---
if __name__ == "__main__":
    print("=== ARSA Attendance System ===\n")

    # Example workflow:
    # 1. Register employees
    # register_employee("EMP001", "photos/john.jpg")
    # register_employee("EMP002", "photos/jane.jpg")

    # 2. Check-in at entrance
    # check_in("photos/entrance_camera.jpg")

    # 3. View data
    view_employees()
    view_attendance()
