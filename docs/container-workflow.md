# Container image workflow

GitHub Container Registry is the default no-extra-infrastructure option. Create a classic or fine-grained GitHub token that can write packages, then authenticate locally without storing the token in this repository:

```bash
export CR_PAT='read interactively from your password manager'
printf '%s' "$CR_PAT" | docker login ghcr.io -u YOUR_USER --password-stdin
unset CR_PAT
```

Build and push an amd64 image from either Apple Silicon Mac:

```bash
export REGISTRY=ghcr.io/YOUR_USER
export IMAGE_NAME=kafka-sre-lab-producer
VERSION=v0.1.0 scripts/build-image.sh ./producer
```

The helper uses Docker Buildx with `--platform linux/amd64`, matching the CX23 workers. Prefer immutable semantic or Git-SHA tags. For a private GHCR image, create a pull secret in `learning-apps` and add it to the Pod template; do not commit registry credentials.

Deploy a template:

```bash
export APP_NAME=producer
export IMAGE=ghcr.io/YOUR_USER/kafka-sre-lab-producer:v0.1.0
export REPLICAS=1
scripts/deploy-app.sh kubernetes/application-templates/producer.yaml
```

For an update, build a new immutable tag, set `IMAGE` to that tag, and rerun the deploy helper. Do not reuse a tag and rely on image pull policy. `envsubst` is supplied by Homebrew `gettext` on macOS.

