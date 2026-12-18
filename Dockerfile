# Official Python image required by the assignment
FROM python:3.13.0-alpine3.20

WORKDIR /app

COPY sum.py /app/

# Keep the container running so Jenkins can use "docker exec".
# CMD (not ENTRYPOINT) lets "docker run" override it.
CMD ["tail", "-f", "/dev/null"]
