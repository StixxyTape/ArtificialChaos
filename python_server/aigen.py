# aigen.py (Final Hybrid: User can choose Google or Replicate for Images)
import os
import vertexai
from PIL import Image
from io import BytesIO
from rembg import remove
import time
import json
import replicate
import requests

# --- Configuration ---
PROJECT_ID = os.getenv("GCP_PROJECT_ID")
LOCATION = os.getenv("GCP_LOCATION")
REPLICATE_API_TOKEN = os.getenv("REPLICATE_API_TOKEN")

# --- We now need variables for all possible models ---
image_model = None
text_model = None

# This is our new master function for generating assets
def generate_image(image_prompt: str, image_provider: str, remove_bg: bool, size: int = 1024, negative_prompt: str = "", aspect_ratio: str = "1:1") -> tuple:
    
    """Generates a full asset, choosing the image provider dynamically."""
    final_image = None

    try:
        print(f"Sending image prompt to Replicate: '{image_prompt}'")
        replicate_input = {
            "prompt": image_prompt,
            "negative_prompt": negative_prompt,
            "disable_safety_checker": True,
            "image_size": size,
            "aspect_ratio": aspect_ratio
        }
        output = replicate.run("prunaai/flux.1-dev:b0306d92aa025bb747dc74162f3c27d6ed83798e08e5f8977adf3d859d0536a3", input=replicate_input)
        if not output: raise ValueError("Replicate did not return any image URLs.")
        
        image_url = output
        print(f"Downloading image from Replicate URL: {image_url}")
        image_response = requests.get(image_url)
        image_response.raise_for_status()
        
        image_obj = Image.open(BytesIO(image_response.content))
        final_image = image_obj
        if remove_bg:
            print("Removing background...")
            final_image = remove(image_obj) # Apply background removal
        print("Image generation from Replicate successful.")
        
    except Exception as e:
        print(f"ERROR during Replicate image generation: {e}")
        return None

    # If we have a generated image, resize it and then get the stats
    """if final_image:
        try:
            print(f"Resizing image to ({size},{size})...")
            final_image = final_image.resize((size, size), Image.LANCZOS)
            
        except Exception as e:
            print(f"ERROR during post-processing: {e}")
            return None"""
            
    return final_image


def generate_text(full_prompt: str) -> dict:
    """Sends a pre-formatted prompt to the LLM and times it."""
    try:
        print(f"Sending text prompt to Replicate: '{full_prompt}'")
        start_time = time.perf_counter()
        replicate_input = {
            "top_p": 1,
            "prompt": full_prompt,
            "messages": [],
            "image_input": [],
            "temperature": 1,
            "system_prompt": "You are an assistant.",
            "presence_penalty": 0,
            "frequency_penalty": 0,
            "max_completion_tokens": 4096
        }
        output = replicate.run("prunaai/flux.1-dev:b0306d92aa025bb747dc74162f3c27d6ed83798e08e5f8977adf3d859d0536a3", input=replicate_input)
        end_time = time.perf_counter()
        duration_ms = (end_time - start_time) * 1000
        print(f"LLM response received in {duration_ms:.0f} ms.")
        if not output: raise ValueError("Replicate did not return any text.")

        """if not response.candidates or not response.candidates[0].content.parts:
            # Handle blocked or empty responses
            reason = "Blocked or Empty"
            try: reason = response.prompt_feedback.block_reason.name
            except Exception: pass
            return {"error": f"LLM response was empty. Reason: {reason}"}"""
        
        #raw_response_text = response.candidates[0].content.parts[0].text
        raw_response_text = output
        
        print(f"--- RAW AI RESPONSE ---\n{raw_response_text}\n--- END RAW AI RESPONSE ---")
                
        try:
            # First, we TRY to parse the response as JSON.
            cleaned_text = raw_response_text.strip().replace("```json", "").replace("```", "")
            parsed_data = json.loads(cleaned_text)
            
            # If we succeed without an error, we return it with type "json"
            print("AI response was detected as VALID JSON.")
            return {
                "type": "json",
                "data": parsed_data,
                "duration_ms": int(duration_ms)
            }
        except json.JSONDecodeError:
            # If json.loads() fails, we CATCH the error and know it's plain text.
            print("AI response was detected as PLAIN TEXT.")
            return {
                "type": "text",
                "data": raw_response_text, # Return the original raw text
                "duration_ms": int(duration_ms)
            }
        
    except Exception as e:
        print(f"ERROR: Failed to get or parse action from LLM. Error: {e}")
        return {"error": f"LLM response error: {e}"}
