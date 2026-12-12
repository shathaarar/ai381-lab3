# Lab 4 local Docker deployment

This folder recreates the Lab 3 API deployment with Terraform and the Docker engine on your laptop. It uses no Azure resources or Azure credit.

## Resources

- `docker_network.lab`: a dedicated, labelled Docker network.
- `docker_image.api`: the Lab 3 image from GHCR, identified by its short commit SHA.
- `docker_container.api`: the API with a restart policy, memory limit, host port, labels and `/health` check.

Terraform's state is kept locally in `terraform.tfstate`. It is ignored by Git. This is convenient for one laptop, but teams usually store state remotely with locking so concurrent edits cannot overwrite one another.

## Apply on Windows with Docker Desktop

Start Docker Desktop and wait until its Linux engine is running. Copy the example variables file and keep the actual file private:

```bash
cp terraform.tfvars.example terraform.tfvars
```

Check that the image and tag exist and are public in the Lab 3 GitHub Container Registry package. Then initialize, format, validate, plan, and apply:

```bash
terraform init
terraform fmt -check -recursive
terraform validate
terraform plan -out=tfplan
terraform apply tfplan
docker ps
curl http://localhost:8000/health
terraform plan
```

The final plan should report no changes. To inspect labels:

```bash
docker inspect api-ai381-shatha --format "{{json .Config.Labels}}"
```

GitHub Actions runs formatting, validation, a Trivy configuration scan, and a plan on pull requests. The plan is posted as a PR comment. It does not apply changes: the runner has its own Docker engine, not the Docker Desktop engine on this laptop. Apply after merging by pulling the changes and running Terraform locally.

## Drift and rebuild evidence

The course asks you to cause and repair drift. Save screenshots of the before and after plans:

```bash
docker update --memory 300m --memory-swap 300m api-ai381-shatha
terraform plan
terraform apply
docker rm -f api-ai381-shatha
terraform plan
terraform apply
curl http://localhost:8000/health
```

Record the destroy and rebuild duration for the video. Do not run `terraform destroy` until you have saved any evidence you need; it removes the local container and network.
