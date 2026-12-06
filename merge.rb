#!/opt/local/bin/ruby -Ku

require 'optparse'
require 'pstore'
require 'yaml'

opt = OptionParser.new
OPTS = Hash.new
OPTS[:indexfile] = "index.db"
opt.on('-i VAL', '--input-index-file VAL') {|v| OPTS[:input_filename] = v}
opt.on('-o VAL', '--output-index-file VAL') {|v| OPTS[:output_filename] = v}
opt.on('-c VAL', '--configfile VAL') {|v| OPTS[:configfile] = v}
opt.parse!(ARGV)

CONF = YAML.load_file(OPTS[:configfile])

input_db = PStore.new(OPTS[:input_filename])
input_db.transaction do
  input_db.roots.each{|name|
    output_db = PStore.new(OPTS[:output_filename])
    output_db.transaction do
      if ! output_db.root?(name)
        output_db[name] = Hash.new
        printf("%s", name);
        input_db[name].each{|key,value|
          output_db[name][key] = value
          printf("\t%s", value)
        }
        printf("\n")
       output_db[name]["hash_algorithm"] = CONF["HASH_ALGORITHM"]
       output_db[name]["path_to_location"] = CONF["DESTINATION_PATH"]
       output_db[name]["destination_host"] = CONF["DESTINATION_HOST"]
      else
        p "[COLLISION FOUND]"
        input_db[name].each{|key, value|
          printf("%s: %s\t%s\n", key, value, output_db[name][key])
        }
      end
    end
  }
end
