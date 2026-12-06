#!/usr/bin/ruby -Ku

require 'optparse'
require 'pstore'
require 'yaml'
require 'openssl'

opt = OptionParser.new
OPTS = Hash.new
OPTS[:indexfile] = "index.db"
opt.on('-f VAL', '--target-file VAL') {|v| OPTS[:filename] = v}
opt.on('-d VAL', '--target-directory VAL') {|v| OPTS[:directory] << v }
#opt.on('-i VAL', '--indexfile VAL') {|v| OPTS[:indexfile] = v}
#opt.on('-c VAL', '--configfile VAL') {|v| OPTS[:configfile] = v}
opt.parse!(ARGV)

def recursive_glob(directory_name)
  filenames = Dir.glob(directory_name)
  all_files_index = Array.new

  filenames.each{|filename|
    if File.ftype(filename) == "directory"
      all_files_index.concat(recursive_glob(filename + "/*"))
    end
  }

  return all_files_index
end


#CONF = YAML.load_file(OPTS[:configfile])

def get_digest(filename)
  digest_class = OpenSSL.const_get("OpenSSL::Digest::" +
                                   CONF["DIGEST_ALGORITHM"].upcase)
  digest_object = digest_class.new
  begin
    File.open(filename, "rb"){|f|
      buf = ""
      while f.read(16384, buf)
        digest_object.update(buf)
      end
    }
  rescue SystemCallError => e
    printf("Error: message digest calulation. %s\n%s\n%s\n", filename,
           e.class, e.message)
  rescue IOError => e
    printf("Error: message digest calulation. %s\n%s\n%s\n", filename,
           e.class, e.message)
  end

  digest = digest_object.hexdigest

  return digest
end

if OPTS[:directory] && OPTS[:filename] == nil
  p "target directory name or file name must be specified."
  exit(0)
else
  all_files_index = Array.new
  all_files_index = recursive_glob(OPTS[:directroy]) if OPTS[:directroy] != nil
  all_files_index << OPTS[:filename] if OPTS[:filename] != nil

  all_files_index.each{|filename|
    digest = get_digest(filename)
    printf("%s\t%s\n", filename, digest)
  }
end

