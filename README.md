# DevOps Final Project: Docker and Jenkins

ECE Paris, MSc M1 2026/2027

## Objective

Automate the build, test and deployment of a small Python script, `sum.py`, which adds two numbers given on the command line. Docker provides the runtime environment and a Jenkins pipeline runs every step.

## Technologies

Python 3.13 (Alpine image), Docker Desktop, Jenkins (declarative pipeline on Windows), Git, GitHub, DockerHub.

## Architecture

```text
GitHub repository -> Jenkins: Build -> Run -> Test -> Deploy -> DockerHub
                                 |      |      |
                              image  container  docker exec sum.py
Post (always): stop and remove the container
```

## File structure

| File | Purpose |
|---|---|
| `sum.py` | Adds two numbers; exits with code 1 on invalid input |
| `Dockerfile` | Builds the Python environment |
| `Jenkinsfile` | Defines the pipeline |
| `test_variables.txt` | Six test cases: first number, second number, expected sum |
| `screenshots/` | Evidence of execution (screenshots and Jenkins console logs) |

The `sys.exit(1)` in the `except` block is indented, unlike in the printed listing, so that valid inputs reach the calculation.

## Part 1: Docker

### Question 1: Dockerfile

```dockerfile
FROM python:3.13.0-alpine3.20
WORKDIR /app
COPY sum.py /app/
CMD ["tail", "-f", "/dev/null"]
```

`tail -f /dev/null` never ends, so the container stays running and Jenkins can call `docker exec`. Because it is a `CMD`, it can be replaced by another command in `docker run`.

### Question 2: Build the image

```bat
docker build -t devops-sum .
```

### Question 3: Run the container

Interactive run with two arguments:

```bat
docker run -it --rm devops-sum python sum.py 5 10
```

Expected output: `15.0`

Detached container, as used by Jenkins:

```bat
docker run -d --name devops-sum-test devops-sum
docker exec devops-sum-test python /app/sum.py 5 10
docker stop devops-sum-test
docker rm devops-sum-test
```

## Part 2: Jenkins pipeline

| Step | What it does |
|---|---|
| Environment | Defines `CONTAINER_ID`, `SUM_PY_PATH`, `DIR_PATH` and `TEST_FILE_PATH` from the Jenkins workspace |
| Build | Builds the image with `docker build` |
| Run | Starts a detached container, stores its ID in `CONTAINER_ID` and checks that it is running |
| Test | Runs `sum.py` with `docker exec` for each line of `test_variables.txt`; a wrong sum fails the pipeline |
| Deploy | Logs in to DockerHub, then tags, pushes and verifies the image; runs only if all tests pass |
| Post | Always stops and removes the container |

Sums are compared with a tolerance of 0.000001, because `1.1 + 2.2` gives `3.3000000000000003` in floating-point arithmetic.

## Test results

Output of `sum.py` inside the Docker container:

| Input | Expected | Result |
|---|---|---|
| 5 10 | 15 | 15.0 |
| 3.5 7.2 | 10.7 | 10.7 |
| -2 4 | 2 | 2.0 |
| 0 0 | 0 | 0.0 |
| -3 -7 | -10 | -10.0 |
| 1.1 2.2 | 3.3 | 3.3000000000000003 |

Missing or non-numeric arguments print a French error message and return exit code 1.

## Jenkins execution evidence

| Build | Result | Console log |
|---|---|---|
| #2 | SUCCESS, 6/6 tests passed, image pushed | [jenkins-build-2.txt](screenshots/jenkins-build-2.txt) |
| #3 | SUCCESS, 6/6 tests passed, image pushed | [jenkins-build-3.txt](screenshots/jenkins-build-3.txt) |
| #4 | SUCCESS, 6/6 tests passed, image pushed | [jenkins-build-4.txt](screenshots/jenkins-build-4.txt) |

Build #1 passed all six tests but failed in the Deploy stage, because DockerHub refused the push. The post section still stopped and removed the container.

### Pipeline configuration

![Jenkins job: repository settings](screenshots/05-jenkins-config-1.png)

![Jenkins job: branch and Jenkinsfile path](screenshots/05-jenkins-config-2.png)

### Build history

![Jenkins build history](screenshots/09-pipeline-success.png)

## DockerHub deployment

1. Create a DockerHub access token with Read & Write permission.
2. In Jenkins, add a "Username with password" credential with the ID `dockerhub-credentials`, using the token as the password.
3. Set `DOCKERHUB_REPO` in the `Jenkinsfile` to your own repository.
4. Run the pipeline.

The token is stored only in Jenkins and is passed to `docker login` through `--password-stdin`.

## Links

- GitHub: https://github.com/Arun-Kumar-Sekar/Devops_Final_Project
- DockerHub: https://hub.docker.com/r/sekararunkumar/devops-sum

## Conclusion

The project covers a complete CI/CD cycle: each pipeline run builds the image, tests the script in a real container, and publishes the image only when every test passes.
