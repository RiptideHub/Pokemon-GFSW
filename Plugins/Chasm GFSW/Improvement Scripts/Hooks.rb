#===============================================================================
# Improvement Scripts - hook helper. After F12 (soft reset) every Ruby-defined
# method comes back as the original, so a hook aliases again whenever the
# method there now isn't this file's wrapper.
# Compared by exact file name: plugin files run as "[Plugin] File.rb" with no
# folder, so in a combined plugin (Chasm GFSW) a folder check would mistake
# another part's hook for ours.
#===============================================================================
module ImprovementScripts
    def self.wrap?(owner, method)
        return false unless owner.method_defined?(method) || owner.private_method_defined?(method)
        file = caller_locations(1, 1)[0].path
        loc = owner.instance_method(method).source_location
        return !(loc && loc[0] == file)
    end
end
