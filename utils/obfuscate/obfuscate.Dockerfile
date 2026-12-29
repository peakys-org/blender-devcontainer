# Usage (from the root of the extension repository):
# docker buildx build --output type=local,dest=. --file .github/workflows/obfuscate.Dockerfile .

# Internal: shared by the stages below, not meant to be passed with --build-arg.
ARG PLATFORM_ARGS="--platform windows.x86_64 --platform linux.x86_64 --platform darwin.x86_64"

# Can be overridden with --build-arg.
ARG EXPIRE_DATE=366
ARG REPOSITORY="."

FROM python:3.14-slim AS python-3.14
ARG PLATFORM_ARGS
ARG EXPIRE_DATE
ARG REPOSITORY
WORKDIR /workspaces/development/
COPY ${REPOSITORY} repository/
RUN python -m pip install --no-cache-dir pyarmor && \
    python -m pip install --no-cache-dir pyarmor.cli.core.windows && \
    python -m pip install --no-cache-dir pyarmor.cli.core.themida && \
    python -m pip install --no-cache-dir pyarmor.cli.core.linux && \
    python -m pip install --no-cache-dir pyarmor.cli.core.darwin && \
    python -m pyarmor.cli cfg plugins + "MultiPythonPlugin"
RUN python -m pyarmor.cli -d generate ${PLATFORM_ARGS} -e ${EXPIRE_DATE} -O dist/ -r -i repository/ && \
    mkdir -p obfuscated && \
    cp -r repository/. obfuscated/ && \
    cp -rf dist/repository/. obfuscated/ && \
    rm -rf dist/

FROM python:3.13-slim AS python-3.13
ARG PLATFORM_ARGS
ARG EXPIRE_DATE
ARG REPOSITORY
WORKDIR /workspaces/development/
COPY ${REPOSITORY} repository/
RUN python -m pip install --no-cache-dir pyarmor && \
    python -m pip install --no-cache-dir pyarmor.cli.core.windows && \
    python -m pip install --no-cache-dir pyarmor.cli.core.themida && \
    python -m pip install --no-cache-dir pyarmor.cli.core.linux && \
    python -m pip install --no-cache-dir pyarmor.cli.core.darwin && \
    python -m pyarmor.cli cfg plugins + "MultiPythonPlugin"
RUN python -m pyarmor.cli -d generate ${PLATFORM_ARGS} -e ${EXPIRE_DATE} -O dist/ -r -i repository/ && \
    mkdir -p obfuscated && \
    cp -r repository/. obfuscated/ && \
    cp -rf dist/repository/. obfuscated/ && \
    rm -rf dist/

FROM python:3.12-slim AS python-3.12
ARG PLATFORM_ARGS
ARG EXPIRE_DATE
ARG REPOSITORY
WORKDIR /workspaces/development/
COPY ${REPOSITORY} repository/
RUN python -m pip install --no-cache-dir pyarmor && \
    python -m pip install --no-cache-dir pyarmor.cli.core.windows && \
    python -m pip install --no-cache-dir pyarmor.cli.core.themida && \
    python -m pip install --no-cache-dir pyarmor.cli.core.linux && \
    python -m pip install --no-cache-dir pyarmor.cli.core.darwin && \
    python -m pyarmor.cli cfg plugins + "MultiPythonPlugin"
RUN python -m pyarmor.cli -d generate ${PLATFORM_ARGS} -e ${EXPIRE_DATE} -O dist/ -r -i repository/ && \
    mkdir -p obfuscated && \
    cp -r repository/. obfuscated/ && \
    cp -rf dist/repository/. obfuscated/ && \
    rm -rf dist/

FROM python:3.11-slim AS python-3.11
ARG PLATFORM_ARGS
ARG EXPIRE_DATE
ARG REPOSITORY
WORKDIR /workspaces/development/
COPY ${REPOSITORY} repository/
RUN python -m pip install --no-cache-dir pyarmor && \
    python -m pip install --no-cache-dir pyarmor.cli.core.windows && \
    python -m pip install --no-cache-dir pyarmor.cli.core.themida && \
    python -m pip install --no-cache-dir pyarmor.cli.core.linux && \
    python -m pip install --no-cache-dir pyarmor.cli.core.darwin && \
    python -m pyarmor.cli cfg plugins + "MultiPythonPlugin"
RUN python -m pyarmor.cli -d generate ${PLATFORM_ARGS} -e ${EXPIRE_DATE} -O dist/ -r -i repository/ && \
    mkdir -p obfuscated && \
    cp -r repository/. obfuscated/ && \
    cp -rf dist/repository/. obfuscated/ && \
    rm -rf dist/

FROM python:3.12-slim AS merge
WORKDIR /workspaces/development/
COPY --from=python-3.14 /workspaces/development/obfuscated/ versions/3.14/
COPY --from=python-3.13 /workspaces/development/obfuscated/ versions/3.13/
COPY --from=python-3.12 /workspaces/development/obfuscated/ versions/3.12/
COPY --from=python-3.11 /workspaces/development/obfuscated/ versions/3.11/
RUN python -m pip install --no-cache-dir pyarmor
RUN python -m pyarmor.cli.merge -O obfuscated/ versions/3.14/ versions/3.13/ versions/3.12/ versions/3.11/

FROM scratch
COPY --from=merge /workspaces/development/obfuscated/ /obfuscate/
