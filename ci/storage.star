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

def index_repo(name):
  return getattr(data.values.storage.index.repos, name)
end

def index_path(name, fips=""):
  return _expand(_index_location(name, fips).path)
end

def index_uri(name, fips=""):
  return "git+ssh://" + index_repo(_index_location(name, fips).repo) + "//" + index_path(name, fips)
end
