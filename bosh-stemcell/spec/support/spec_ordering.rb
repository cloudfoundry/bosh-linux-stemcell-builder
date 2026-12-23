RSpec.configure do |config|
  config.register_ordering(:global) do |list|
    # The security_spec groups check that every expected test case has run, so they must
    # come after all other groups; the stig check runs at the very end.
    # Build the order in one pass: modifying the list while iterating it skips groups.
    security_specs, other_specs = list.partition { |example_group| example_group.metadata[:security_spec] }
    stig_specs, other_security_specs = security_specs.partition { |example_group| example_group.metadata[:stig_spec] }
    other_specs + other_security_specs + stig_specs
  end
end
