#/bin/sh

NKF=/opt/local/bin/nkf
RUBY=/Users/reo/.rbenv/shims/ruby

rm index_sorted.tsv
rm \#index_sorted.tsv\#
rm index/index_HDD0{1..9}.tsv
rm index/index_HDD{10..49}.tsv
rm index/index_HDD{50..52}_2K.tsv

#index_arch*
for i in `seq 1 4`
do
    ${NKF} --ic=UTF-8-MAC --oc=UTF-8 index/index_arch$i.tsv >> index_sorted.tsv
done

for i in `seq 1 9`
do
    if [ ! -e index/index_HDD0$i.tsv ]; then
	${RUBY} ./pstore.rb -t -i index/index_HDD0$i.db > index/index_HDD0$i.tsv
    fi
    ${NKF} --ic=UTF-8-MAC --oc=UTF-8 index/index_HDD0$i.tsv >> index_sorted.tsv
done

for i in `seq 10 49` 
do
    if [ ! -e index/index_HDD$i.tsv ]; then
	${RUBY} ./pstore.rb -t -i index/index_HDD$i.db > index/index_HDD$i.tsv
    fi
    ${NKF} --ic=UTF-8-MAC --oc=UTF-8 index/index_HDD$i.tsv >> index_sorted.tsv
done

for i in `seq 50 52` 
do
    if [ ! -e index/index_HDD${i}_2K.tsv ]; then
	${RUBY} ./pstore.rb -t -i index/index_HDD${i}_2K.db > index/index_HDD${i}_2K.tsv
    fi
    ${NKF} --ic=UTF-8-MAC --oc=UTF-8 index/index_HDD${i}_2K.tsv >> index_sorted.tsv
done
