# FIPS Stemcells

FIPS stemcells are not public. The pipeline uploads them to two private GCS buckets:

| Bucket                               | Contents                    |
|--------------------------------------|-----------------------------|
| `bosh-core-stemcells-candidate-fips` | Candidate builds            |
| `bosh-core-stemcells-fips`           | Published stemcells         |

The folders inside these buckets are set by the `candidate_fips` and `published_fips` locations in [ci/pipeline-storage.yml](../ci/pipeline-storage.yml).

## Using FIPS Stemcells

Working groups retrieve FIPS stemcells with the [bosh-io-stemcell](https://github.com/concourse/bosh-io-stemcell-resource) Concourse resource, version 1.2.1 or later, and pass HMAC credentials:

```yaml
resources:
- name: stemcell
  type: bosh-io-stemcell
  source:
    name: bosh-aws-xen-hvm-ubuntu-jammy-fips-go_agent
    auth:
      access_key: ((access_key-credhub_ref))
      secret_key: ((secret_key-credhub_ref))
```

## Granting Access

### Working Group

1. Create a service account in your own GCP project.
2. Create [HMAC keys](https://cloud.google.com/storage/docs/authentication/hmackeys) for it and store them in CredHub for the resource above.
3. Send the service account email (for example `test-dev@myproject.iam.gserviceaccount.com`) to the bucket owners.

### Bucket Owners

Requires the [gcloud CLI](https://cloud.google.com/sdk/docs/install).

Log in and select the `cloud-foundry-310819` project:

```shell
gcloud auth login
gcloud config set project cloud-foundry-310819
```

Grant the service account read access to the published bucket. Replace `SERVICE_ACCOUNT` with the email from the working group:

```shell
export bucket="gs://bosh-core-stemcells-fips"
export service_account="SERVICE_ACCOUNT"

# new objects
gcloud storage buckets update "${bucket}" --add-default-object-acl-grant="entity=user-${service_account},role=READER"
# the bucket itself
gcloud storage buckets update "${bucket}" --add-acl-grant="entity=user-${service_account},role=READER"
# existing objects
gcloud storage objects update "${bucket}/**" --add-acl-grant="entity=user-${service_account},role=READER"
```

These ACL commands only work while the bucket uses fine-grained access control. Check with:

```shell
gcloud storage buckets describe "${bucket}" --format="value(uniform_bucket_level_access)"
```

If this prints `True`, grant access with IAM instead:

```shell
gcloud storage buckets add-iam-policy-binding "${bucket}" \
  --member="serviceAccount:${service_account}" --role=roles/storage.objectViewer
```

Reference: <https://cloud.google.com/storage/docs/access-control>
