while line = STDIN.gets
  printf line.gsub("\u301c","\uff5e").gsub("\u2014","\u2015")
end
