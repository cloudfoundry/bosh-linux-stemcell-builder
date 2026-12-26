load("@ytt:assert", "assert")
load("@ytt:data", "data")

def _expand(text):
  details = data.values.stemcell_details
  return text.replace("<os_name>", details.os_name).replace("<os_short_name>", details.os_short_name).replace("<branch>", details.branch)
end

def _key(name, fips):
  return name + fips.replace("-", "_")
end

def _location(name, fips):
  return getattr(data.values.storage.locations, _key(name, fips))
end

def _index_location(name, fips):
  return getattr(data.values.storage.index.locations, _key(name, fips))
end

# fips is the pipeline's FIPS suffix ("" or "-fips"); it selects <name>_fips.
def storage_bucket(name, fips=""):
  return _location(name, fips).bucket
end

def storage_prefix(name, fips=""):
  return _expand(_location(name, fips).prefix)
end

def storage_path(name, fips=""):
  return (storage_bucket(name, fips) + "/" + storage_prefix(name, fips)).rstrip("/")
end

def storage_url(name, fips=""):
  return "s3://" + data.values.storage.endpoint + "/" + storage_path(name, fips)
end

def storage_endpoint():
  return data.values.storage.endpoint
end

def storage_endpoint_url():
  return "https://" + storage_endpoint()
end

def _index_repo(name):
  return getattr(data.values.storage.index.repos, name)
end

def index_path(name, fips=""):
  return _expand(_index_location(name, fips).path)
end

def index_uri(name, fips=""):
  return "git+ssh://" + _index_repo(_index_location(name, fips).repo).uri + "//" + index_path(name, fips)
end

def index_private_key(name, fips=""):
  return "((" + _index_repo(_index_location(name, fips).repo).deploy_key + ".private_key))"
end

def _tasks_repo():
  return _index_repo(data.values.storage.index.tasks_repo)
end

def index_tasks_uri():
  return _tasks_repo().uri
end

def index_tasks_private_key():
  return "((" + _tasks_repo().deploy_key + ".private_key))"
end

# For index paths passed to tasks, which write them into the tasks_repo clone.
def task_index_path(name, fips=""):
  repo = _index_location(name, fips).repo
  tasks_repo = data.values.storage.index.tasks_repo
  if repo != tasks_repo:
    assert.fail("index location " + _key(name, fips) + " is in repo " + repo + ", but tasks write index paths into tasks_repo " + tasks_repo)
  end
  return index_path(name, fips)
end
