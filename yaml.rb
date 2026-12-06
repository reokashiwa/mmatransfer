#!/usr/bin/ruby -Ku

require 'yaml'
require 'optparse'
require 'pp'
 
opt = OptionParser.new
OPTS = Hash.new
opt.on('-c VAL', '--configfile VAL') {|v| OPTS[:configfile] = v}
opt.parse!(ARGV)

CONF = YAML.load_file(OPTS[:configfile])
p CONF["MD5_PATH"]
p CONF["GSISSH_PORT"]
