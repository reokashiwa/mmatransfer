#/usr/bin/ruby

require 'openssl'
require 'digest'
require 'benchmark'

digest_algorithm_name = ARGV[0]

if OpenSSL::Digest.const_defined?(digest_algorithm_name.upcase)
  algorithm_classname = "OpenSSL::Digest::#{digest_algorithm_name.upcase}"
  algorithm_class = OpenSSL.const_get(algorithm_classname)

  digest = algorithm_class.new

  size = 2147483647
  while size < 4148166656
    100.times{
      # p "hoge"
      result = Benchmark.realtime do
        begin
          File.open(ARGV[1], "rb"){|f|
            buf = ""
            while f.read(size, buf)
              digest.update(buf)
            end
          }
        rescue SystemCallError => e
          printf("Error: message digest calulation. %s\n%s\n%s\n", ARGV[1],
                 e.class, e.message)
        rescue IOError => e
          printf("Error: message digest calulation. %s\n%s\n%s\n", ARGV[1],
                 e.class, e.message)
        end
      end
      printf("%d\t%f\n", size, result)
      STDOUT.flush
      # p digest.hexdigest
    }
    size = size * 2
  end
end

#p defined?()
