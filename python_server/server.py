# server.py (Corrected for Multipurpose Endpoints)

from flask import Flask, request, jsonify
import io
import base64

# FIX 1: Import the new, correct function names from our aigen module.
from aigen import generate_image, generate_text

app = Flask(__name__)

# This endpoint now ONLY generates and returns an image.
@app.route('/generate_image', methods=['POST'])
def handle_image_generation():
    data = request.get_json()
    required_keys = ['image_provider', 'image_prompt']
    if not data or not all(key in data for key in required_keys):
        return jsonify({"error": f"Payload must include {required_keys}"}), 400
    
    # This logic is already perfect. No changes needed inside here.
    image_provider = data['image_provider']
    image_prompt = data['image_prompt']
    image_size = int(data.get('image_size', 1024))
    negative_prompt = data.get("negative_prompt", "")
    remove_bg = str(data.get("remove_bg", True)).lower() == 'true'
    aspect_ratio = data.get("aspect_ratio", "1:1")
    
    print(f"Received job for provider '{image_provider}' with image prompt: '{image_prompt}'")
    if negative_prompt:
        print(f"Using negative prompt: '{negative_prompt}'")

    final_image_object = generate_image(
        image_prompt=image_prompt,
        image_provider=image_provider,
        size=image_size,
        negative_prompt=negative_prompt,
        remove_bg=remove_bg,
        aspect_ratio=aspect_ratio
    )

    if final_image_object is None:
        print("ERROR: Image generation failed.")
        return jsonify({"error": "Failed to generate the image."}), 500

    # Convert the image to a Base64 text string
    buffered = io.BytesIO()
    final_image_object.save(buffered, format="PNG")
    img_str = base64.b64encode(buffered.getvalue()).decode("utf-8")

    response_data = {
        "image_base64": img_str
    }

    print("Sending image data back to client.")
    return jsonify(response_data)


# This endpoint now ONLY generates and returns text (stats, actions, lore, etc.)
@app.route('/generate_text', methods=['POST'])
def handle_text_generation():
    data = request.get_json()
    if not data or 'prompt' not in data:
        return jsonify({"error": "Payload must include 'prompt'"}), 400

    prompt = data['prompt']
    
    # FIX 2: Call the new generic 'generate_text' function
    result = generate_text(prompt)

    if "error" in result:
        return jsonify(result), 500
    else:
        # This generic print is better as we don't know what kind of text we made
        print(f"Sending text response back to client.")
        return jsonify(result)

# For local testing. Use a production server like Gunicorn for deployment.
if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000)