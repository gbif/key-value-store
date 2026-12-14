#!/bin/bash
set -euo pipefail

MODULE="kvs-indexing"

POM_VERSION=$1
MODULE_DIR=${2:-./${MODULE}}
JAR_FILE=${MODULE}-${POM_VERSION}-shaded.jar

IMAGE=docker.gbif.org/${MODULE}:${POM_VERSION}
IMAGE_LATEST=docker.gbif.org/${MODULE}:latest

if [[ ! -f "${MODULE_DIR}/target/${JAR_FILE}" ]]; then
  echo "Jar not found: ${MODULE_DIR}/target/${JAR_FILE}" >&2
  exit 1
fi

echo "Building Docker image: ${IMAGE}"
docker build -f "./${MODULE}/docker/Dockerfile" "${MODULE_DIR}" --build-arg "JAR_FILE=${JAR_FILE}" -t "${IMAGE}"

echo "Pushing Docker image to the repository"
docker push "${IMAGE}"

if [[ "${IS_M2RELEASEBUILD:-}" = true ]]; then
  echo "Updated latest tag pointing to the newly released ${IMAGE}"
  docker tag "${IMAGE}" "${IMAGE_LATEST}"
  docker push "${IMAGE_LATEST}"
fi

echo "Removing local Docker image: ${IMAGE}"
docker rmi "${IMAGE}"

if [[ "${IS_M2RELEASEBUILD:-}" = true ]]; then
  echo "Removing local Docker image with latest tag: ${IMAGE_LATEST}"
  docker rmi "${IMAGE_LATEST}"
fi
