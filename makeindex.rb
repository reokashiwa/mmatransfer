#!/opt/local/bin/ruby -Ku

require 'optparse'

opt = OptionParser.new
OPTS = Hash.new
OPTS[:target] = Array.new
opt.on('-f VAL', '--target-file VAL') {|v| OPTS[:filename] = v}
opt.on('-d VAL', '--target-directory VAL') {|v| OPTS[:target] << v }
opt.parse!(ARGV)

target_directories = Array.new
OPTS[:target].each{|directory_name|
  target_directories << directory_name.to_s + "/*"
}

def recursive_glob(directory_name)
  filenames = Dir.glob(directory_name)
  filenames.each{|filename|
    recursive_glob(filename + "/*") if File.ftype(filename) == "directory"
    p filename if /\.mpg/ =~ filename || /\.ts/ =~ filename
  }
end

if target_directories.empty? && OPTS[:filename] == nil
  p "target directory must be specified."
  exit(0)
elsif 
  target_directories.each{|directory_name|
    recursive_glob(directory_name)
  }
  p OPTS[:filename] if OPTS[:filename] != nil
end
