# Employee Attendance System

A face recognition-based attendance system using the ARSA Face Recognition API.

## Setup

```bash
pip install arsa-face-recognition
export ARSA_API_KEY="your-api-key"
```

## Usage

```python
from main import register_employee, check_in, view_attendance

# Register employees
register_employee("EMP001", "photos/john.jpg")
register_employee("EMP002", "photos/jane.jpg")

# Employee checks in via camera photo
check_in("photos/entrance_capture.jpg")

# View today's log
view_attendance()
```

## Get API Key

Sign up free at [faceapi.arsa.technology](https://faceapi.arsa.technology/auth/register) — 100 API calls/month included.
