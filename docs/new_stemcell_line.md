# Creating a new stemcell line

1. Create a new branch from the passing commit you want to release from. Use `ubuntu-${short_name}` format for branch name.

   ```shell
   export short_name="jammy"
   
   git switch -c ubuntu-${short_name} {commit}
   ```

2. Update `ci/pipeline-vars.yml` with the appropriate values

    ```yaml
    #@data/values
    stemcell_details:
      branch: ubuntu-jammy
      #! GCP cost-attribution label value, conventionally stemcell-builder-<branch>
      pipeline_label: stemcell-builder-ubuntu-jammy
    # ...
    blobstore_types:
      - dav
    # ...
    ```

3. Leave `ci/pipeline-storage.yml` as it is. Its locations use placeholders
   such as `<os_name>`, so the new line gets its own folders from
   `ci/pipeline-vars.yml`. Upload the ovftool for the new OS, see
   [Docker Images and VMware ovftool](../README.md#docker-images-and-vmware-ovftool).

4. Update `STEMCELL_LINE` in `ci/configure.sh`:
 
    ```shell
    STEMCELL_LINE="ubuntu-${short_name}"
    ```

5. Add, commit, and push the new branch.

    ```shell
    git push --set-upstream origin HEAD
    ```
6. Configure the new pipeline:

    ```shell
    ./ci/configure.sh
    ```

7. Once configured, the stemcell pipeline should automatically trigger.
