ruby pstore.rb -t -i index/index_HDD$1.db --title-only |LANG=C sort > index_HDD$1\_mac.txt

#nkf -u -Lu /Volumes/ボリューム/index.txt |sed "s/`echo -ne '\u301c'`/`echo -ne '\uff5e'`/g"|sed "s/`echo -ne '\u2014'`/`echo -ne '\u2015'`/g"|LANG=C sort > index_HDD$1\_win.txt
nkf -u -Lu /Volumes/ボリューム/index.txt |ruby translation.rb|LANG=C sort > index_HDD$1\_win.txt
#nkf -u -Lu /Volumes/ボリューム/index.txt |sed "s/${WAVE}/${TILDE}/g"|sed "s/${EMDASH}/${WIDEDASH}/g"|LANG=C sort > index_HDD$1\_win.txt
diff -u index_HDD$1\_win.txt index_HDD$1\_mac.txt | grep -e "^-" -e "^+" > HDD$1.diff
rm index_HDD$1\_win.txt index_HDD$1\_mac.txt
cat HDD$1.diff
