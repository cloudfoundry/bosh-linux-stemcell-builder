load("@ytt:assert", "assert")
load("@ytt:data", "data")

def _expand(text):
  details = data.values.stemcell_details
  return text.replace("<os_name>", details.os_name).replace("<os_short_name>", details.os_short_name).replace("<branch>", details.branch)
end

def _location(name):
  return getattr(data.values.storage.locations, name)
end

def _index_location(name):
  return getattr(data.values.storage.index.locations, name)
end

def _index_repo(name):
  return getattr(data.values.storage.index.repos, name)
end

def _tasks_repo():
  return _index_repo(data.values.storage.index.tasks_repo)
end

def _private_key(repo):
  return "((" + repo.deploy_key + ".private_key))"
end

def storage_bucket(name):
  return _location(name).bucket
end

def storage_prefix(name):
  return _expand(getattr(_location(name), "prefix", ""))
end

def storage_path(name):
  return (storage_bucket(name) + "/" + storage_prefix(name)).rstrip("/")
end

def storage_url(name):
  return "s3://" + storage_endpoint() + "/" + storage_path(name)
end

def storage_endpoint():
  return data.values.storage.endpoint
end

def storage_endpoint_url():
  return "https://" + storage_endpoint()
end

def index_path(name):
  return _expand(_index_location(name).path)
end

def index_uri(name):
  return "git+ssh://" + _index_repo(_index_location(name).repo).uri + "//" + index_path(name)
end

def index_private_key(name):
  return _private_key(_index_repo(_index_location(name).repo))
end

def index_tasks_uri():
  return _tasks_repo().uri
end

def index_tasks_private_key():
  return _private_key(_tasks_repo())
end

# For index paths passed to tasks, which write them into the tasks_repo clone.
def task_index_path(name):
  repo = _index_location(name).repo
  tasks_repo = data.values.storage.index.tasks_repo
  if repo != tasks_repo:
    assert.fail("index location " + name + " is in repo " + repo + ", but tasks write index paths into tasks_repo " + tasks_repo)
  end
  return index_path(name)
end
