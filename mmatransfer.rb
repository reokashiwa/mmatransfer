#!/opt/local/bin/ruby -Ku

require 'optparse'
require 'pstore'
require 'yaml'
require 'openssl'

opt = OptionParser.new
OPTS = Hash.new
OPTS[:target] = Array.new
OPTS[:indexfile] = "index.db"
OPTS[:configfile] = "conf.yaml"
OPTS[:mode] = "index"
opt.on('-f VAL', '--target-file VAL') {|v| OPTS[:filename] = v}
opt.on('-d VAL', '--target-directory VAL') {|v| OPTS[:target] << v }
opt.on('-i VAL', '--indexfile VAL') {|v| OPTS[:indexfile] = v}
opt.on('-c VAL', '--configfile VAL') {|v| OPTS[:configfile] = v}
opt.on('-m MODE', '--mode MODE',
       %w[index copy transfer],
       'Operation mode (default: index)') do |v|
  OPTS[:mode] = v
end

opt.on('-h', '--help', 'Show this help message') do
  puts opt
  exit(0)
end
opt.parse!(ARGV)

target_directories = Array.new
OPTS[:target].each{|directory_name|
  target_directories << directory_name.to_s + "/*"
}

CONF = YAML.load_file(OPTS[:configfile])
case OPTS[:mode]
when "copy"
  unless %w[CP CopyItem WINCP].include?(CONF["TRANSFER_METHOD"])
    abort "Invalid TRANSFER_METHOD for copy mode."
  end
when "transfer"
  unless CONF["TRANSFER_METHOD"] == "GSISCP"
    abort "Invalid TRANSFER_METHOD for transfer mode."
  end
end

def process_file(filename)
  digest = get_digest(filename)

  case OPTS[:mode]
  when "index"
    # Nothing more to do.
  when "copy", "transfer"
    mmatransfer(digest, filename)
  end

  return digest
end

def recursive_glob(directory_name)
  p directory_name
  Dir.glob(directory_name) {|filename|
    p filename
    if /\.mpg/ =~ filename || /\.ts/ =~ filename || /\.m2ts/ =~ filename
			process_file(filename)
    end
  }
end

def get_digest(filename)
  db = PStore.new(OPTS[:indexfile])

  if FileTest.exist?(filename)
    basename  = File.basename(filename)
    filesize  = FileTest.size(filename)
    digest = String.new
    record_exist = false
  else
    printf("Filename: %s does not exist. exit.\n", filename)
    exit(1)
  end

  db.transaction do
    db.roots.each{|name|
      if basename == db[name]["basename"] && filesize == db[name]["filesize"]
        record_exist = true
        printf("%s\t record exists.\n", name)
        digest = name
        break
      end
    }
  end

  if ! record_exist
    printf("%s\t record does not exists. Calculate message digest.\n",
           basename)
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
    addDB(digest, filename)
  end

  return digest
end

def mmatransfer(digest, filename)

  dstFileExist = false
  filesize  = FileTest.size(filename)
  basename  = File.basename(filename)

  case CONF["TRANSFER_METHOD"]
  when "CP"
    destination_filename = CONF["CP_DESTINATION_PATH"] + "/" + digest
    dstFileExist = FileTest.exist?(destination_filename)
    exec_command = "cp -a" + ' "' + filename + '" "' + destination_filename + '"'
  when "GSISCP"
    exec_command = CONF["GSISSH_PATH"] + " -p " + CONF["GSISSH_PORT"].to_s + 
                   " " + CONF["GSISSH_HOST"] + " ls -l " + CONF["DST_DIR"] +
                   "/" + digest
    result = `#{exec_command}`
    dstFileExist = true if result.split(" ")[ 4 ] == filesize.to_s

    exec_command = CONF["GSISCP_PATH"] + " -P " + CONF["GSISSH_PORT"].to_s +
                   ' "' + filename + '" ' + 
                   CONF["GSISSH_HOST"] + ":" + CONF["DST_DIR"] + "/" + digest
  when "CopyItem"
    destination_filename = CONF["CopyItem_DESTINATION_PATH"] + "\\" + digest
    dstFileExist = FileTest.exist?(destination_filename)
    exec_command = "Copy-Item" + ' "' + filename + '" "' + destination_filename + '"'
  when "WINCP"
    destination_filename = CONF["WINCP_DESTINATION_PATH"] + "\\" + digest
    dstFileExist = FileTest.exist?(destination_filename)
    exec_command = "copy " + ' "' + filename.gsub('/', '\\') + '" "' + destination_filename.gsub('/', '\\') + '"'
  end

  if dstFileExist
    printf("Filename:%s is Exist (%s).\n", basename, digest)
  else
    p exec_command
    start_time = Time.now.to_i
    result = `#{exec_command}`
    end_time = Time.now.to_i
    printf("%s\t%s\t%d [sec]\n", basename, filesize, (end_time - start_time))
  end
end

def addDB(digest, filename)

  basename  = File.basename(filename)
  filesize  = FileTest.size(filename)
  db = PStore.new(OPTS[:indexfile])

  db.transaction do
    if db[digest] == nil
      ctime = File.ctime(filename) if File.ctime(filename) != nil
      result = `#{CONF["FFMPEG_PATH"]} -i "#{filename}" 2>&1`
      resultArray = result.split(/\n[\s]*/)
      duration = String.new
      start = String.new
      bitrate = String.new
      width = String.new
      height = String.new
      resultArray.each{|res|
        if /Duration.*start.*bitrate/ =~ res
          duration = res.split(/,/)[ 0 ].scan(/[\d:\.]+/)[ 1 ]
          start    = res.split(/,/)[ 1 ].scan(/[\d\.]+/)[ 0 ]
          bitrate  = res.split(/,/)[ 2 ].scan(/\d+/)[ 0 ]
        elsif /Stream.*Video/ =~ res
          width  = res.scan(/[0-9]+x[0-9]+/)[ 1 ].split('x')[ 0 ]
          height = res.scan(/[0-9]+x[0-9]+/)[ 1 ].split('x')[ 1 ]
        end
      }
      printf("%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n", 
             basename,
             filesize,
             ctime,
             duration,
             start, 
             bitrate,
             width,
             height)
      db[digest] = Hash.new
      db[digest]["basename"] = basename
      db[digest]["filesize"] = filesize
      db[digest]["ctime"] = ctime
      db[digest]["duration"] = duration if duration != nil
      db[digest]["start"] = start       if start != nil
      db[digest]["bitrate"] = bitrate   if bitrate != nil
      db[digest]["width"] = width       if width != nil
      db[digest]["height"] = height     if height != nil
    end
  end
end

algorithm_name = CONF["DIGEST_ALGORITHM"].upcase
if ! OpenSSL::Digest.const_defined?(algorithm_name)
  printf("Message digest algorithm: %s is not supported\n", algorithm_name)
  exit(1)
end

if target_directories.empty? && OPTS[:filename] == nil
  p "target directory must be specified."
  exit(0)
else
  target_directories.each{|directory_name|
    recursive_glob(directory_name)
  }
  if OPTS[:filename] != nil
    filename = OPTS[:filename]
    digest = get_digest(filename) 
    mmatransfer(digest, filename)
  end
end
