"""Basic usage examples for ARSA Face Recognition API Python client."""

from arsa_face_recognition import ARSAFaceClient

# Initialize client with your API key
client = ARSAFaceClient("your-api-key-here")

# --- Face Analytics (age, gender, liveness) ---
result = client.analyze_face("photo.jpg")
for face in result["faces"]:
    print(f"Age: {face['age']}, Gender: {face['gender']}, Real: {face['passive_liveness']['is_real_face']}")

# --- Register a face ---
result = client.register_face("employee_001", "john.jpg")
print(result["message"])  # "employee_001 registered successfully"

# --- Recognize a face ---
result = client.recognize_face("unknown.jpg")
for face in result["faces"]:
    print(f"Identity: {face['recognition_uidresult']} (confidence: {face['recognition_confidence']})")
    print(f"Age: {face['age']}, Gender: {face['gender']}")

# --- Compare two faces (1:1 verification) ---
result = client.validate_faces("selfie.jpg", "id_photo.jpg")
print(f"Match: {result['match_result']}, Score: {result['similarity_score']}")

# --- Check liveness ---
result = client.check_liveness("selfie.jpg")
print(f"Real face: {result['faces'][0]['is_real_face']}")

# --- View registered faces ---
result = client.view_database()
print(f"Registered faces: {result['face_ids']}")

# --- Delete a face ---
client.delete_face("employee_001")

# --- Reset entire database ---
# client.reset_database()  # Uncomment to delete ALL faces
