# Use an official Python base image
FROM python:3.9-slim

# Fix the warning by using the key=value format
ENV PYTHONUNBUFFERED=True

# --- UPDATED SECTION ---
# Install a more complete set of build tools and system dependencies
# build-essential contains C/C++ compilers
# python3-dev contains the files to build Python-native extensions
RUN apt-get update && apt-get install -y build-essential python3-dev libgl1-mesa-glx --no-install-recommends

# Set the working directory inside the container
WORKDIR /app

# Copy the requirements file and install the dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy the rest of your application code (your .py files) into the container
COPY . .

# Tell Docker that your app will listen on port 8080
EXPOSE 8080

# The command to run your app when the container starts
CMD ["gunicorn", "--bind", "0.0.0.0:8080", "--workers", "1", "--threads", "8", "--timeout", "0", "server:app"]