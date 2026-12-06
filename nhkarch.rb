#!/opt/local/bin/ruby -Ku

require 'optparse'
require 'pstore'

opt = OptionParser.new
OPTS = Hash.new
OPTS[:target] = Array.new
OPTS[:indexfile] = "index.db"
opt.on('-f VAL', '--filename VAL') {|v| OPTS[:filename] = v}
opt.on('-t VAL', '--target VAL') {|v| OPTS[:target] << v }
opt.on('-i VAL', '--indexfile VAL') {|v| OPTS[:indexfile] = v}
opt.parse!(ARGV)

targetDirs = Array.new
OPTS[:target].each{|dirname|
  targetDirs << dirname.to_s + "/*"
}

def recGlob(dirname)
  filenames = Dir.glob( dirname )
  filenames.each{|filename|
    recGlob(filename + "/*") if File.ftype(filename) == "directory"
#     if File.ftype(filename) == "file"
#       print File.basename(filename) 
#       # print File.atime(filename).to_a
#     end
#    md5 = `/sbin/md5 -q "#{filename}" 2>&1`
#    md5.chomp!
    #getRes(md5, filename) if /\.mpg/ =~ filename
    #getRes(filename) if /\.mpg/ =~ filename
    getRes(filename) if /\.mpg/ =~ filename || /\.ts/ =~ filename
  }
end

#def getRes(md5, filename)
def getRes(filename)
  # db = PStore.new("index.db")
  db = PStore.new(OPTS[:indexfile])

  basename  = File.basename(filename)
  filesize  = FileTest.size(filename)
  recordExist = false

  db.transaction do
    db.roots.each{|name|
      if basename == db[name]["basename"] && filesize == db[name]["filesize"]
        recordExist = true
        p "recordExist = true"
        break
      end
    }
  end

  if ! recordExist
    md5 = `/sbin/md5 -q "#{filename}" 2>&1`
    md5.chomp!
    # p md5

    db.transaction do
      if db[md5] == nil
        printf("db[%s] == nil\n", md5)
        ctime = File.ctime(filename) if File.ctime(filename) != nil
        result = `ffmpeg -i "#{filename}" 2>&1`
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
            printf("\t%s", duration)
          elsif /Stream.*Video/ =~ res
            width  = res.scan(/[0-9]+x[0-9]+/)[ 1 ].split('x')[ 0 ]
            height = res.scan(/[0-9]+x[0-9]+/)[ 1 ].split('x')[ 1 ]
            printf("\t%s\t%s", width, height)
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
        db[md5] = Hash.new
        db[md5]["basename"] = basename
        db[md5]["filesize"] = filesize
        db[md5]["ctime"] = ctime
        db[md5]["duration"] = duration if duration != nil
        db[md5]["start"] = start       if start != nil
        db[md5]["bitrate"] = bitrate   if bitrate != nil
        db[md5]["width"] = width       if width != nil
        db[md5]["height"] = height     if height != nil
      end
    end
  end
end

if targetDirs.empty? && OPTS[:filename] == nil
  p "target directory must be specified."
  exit(0)
elsif 
  targetDirs.each{|dirname|
    recGlob(dirname)
  }
  getRes(OPTS[:filename]) if OPTS[:filename] != nil
end

#getRes("~/Movies/sample.mpg")
