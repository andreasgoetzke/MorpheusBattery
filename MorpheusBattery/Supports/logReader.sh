IFS=$'\n'
if [ "x$1" = "xmac" ]; then
    # Tightened predicate with correct precedence and reduced scope
    PRED='subsystem == "com.apple.bluetooth" AND (category == "CBStackDeviceMonitor" OR category == "Server.GATT" OR category == "CBPowerSource") AND (eventMessage CONTAINS "Battery" OR eventMessage CONTAINS "statedump: 0x001A" OR eventMessage CONTAINS "statedump: 0x001D")'
    # Optionen einzeln ausschreiben: Wegen IFS=$'\n' würde "$STYLE" als EIN Argument ankommen
    # („--style compact“), und eine Option --level kennt log show nicht. Beides ließ log abbrechen.
    # Prefer START_TS (absolute time, Format "Y-M-D H:m:s+zzzz") if provided; otherwise a short --last window ($2)
    if [ -n "$START_TS" ]; then
        data=$(/usr/bin/nice -n 19 /usr/bin/log show --style compact --info --predicate "$PRED" --start "$START_TS")
    else
        WINDOW="${2:-10m}"
        data=$(/usr/bin/nice -n 19 /usr/bin/log show --style compact --info --predicate "$PRED" --last "$WINDOW")
    fi

    #data=`log show --process bluetoothd --info --last $1|grep -E "com.apple.bluetooth:Server.GATT.*statedump|com.apple.bluetooth:CBStackDeviceMonitor.*Battery"`
    btData=""
    btLoaded=0
    load_bt_data() {
        if [ "$btLoaded" = "0" ]; then
            btData=`/usr/sbin/system_profiler SPBluetoothDataType 2>/dev/null`
            btLoaded=1
        fi
    }

    for i in `echo "$data"|grep "Battery"|grep -v "CBPowerSource"|grep -iv "VID 0x004C"`
    do
        time=`echo $i|awk '{print $1"T"$2}'`
        name=`echo $i|grep -o ", Nm '.*', PID"|sed "s/, Nm '//g;s/', PID//g"`
        type=`echo $i|grep -o ", DvT [A-z]*"|sed "s/, DvT //g"`
        batt=`echo $i|grep -o ", Battery M [+-]*[0-9]*%"|grep -o "\d*"`
        stat=`echo $i|grep -o ", Battery M [+-]*[0-9]*%"|grep -Eo "\+|\-"`
        mac=`echo $i|grep -o ", BDA [A-z0-9:]*"|sed "s/, BDA //g"`
        vid=`echo $i|grep -o ", VID 0x[A-z0-9]*"|sed "s/, VID //g"`
        pid=`echo $i|grep -o ", PID 0x[A-z0-9]*"|sed "s/, PID //g"`
        if [ "x$batt" != "x" ]; then
            echo "{\"time\": \"$time\", \"vid\": \"$vid\", \"pid\": \"$pid\", \"type\": \"$type\", \"mac\": \"$mac\", \"name\": \"$name\", \"level\": $batt, \"status\": \"$stat\"}"
        fi
    done
    # Neuere macOS-Versionen melden den Akkustand vieler BLE-Geräte anderer Hersteller (Mi Mouse, Keychron …)
    # nur noch unter der Kategorie CBPowerSource, ohne Bluetooth-Adresse. Die Adresse kommt aus dem Abschnitt
    # „Connected:“ von system_profiler (VID+PID+Name, dann VID+PID, dann Name); nicht verbundene Geräte entfallen.
    # Je Gerät nur die neueste Meldung ausgeben.
    cbData=`echo "$data"|grep "CBPowerSource"|grep ", Battery "|grep -iv "VID 0x004C"|grep -v ", Present no"`
    if [ -n "$cbData" ]; then
        load_bt_data
        /usr/bin/awk '
            function trim(s) { sub(/^[ \t]+/, "", s); sub(/[ \t]+$/, "", s); return s }
            function hex(s) { if (match(s, /0[xX][0-9A-Fa-f]+/)) return "0x" toupper(substr(s, RSTART + 2, RLENGTH - 2)); return "" }
            function esc(s) { gsub(/\\/, "\\\\", s); gsub(/"/, "\\\"", s); gsub(/\t/, " ", s); return s }
            function flush() {
                if (dAddr != "") {
                    n = tolower(dName); v = tolower(dVid ":" dPid)
                    if (dVid != "" && dPid != "") { if (!((v ":" n) in byVPN)) byVPN[v ":" n] = dAddr; if (!(v in byVP)) byVP[v] = dAddr }
                    if (n != "" && !(n in byName)) byName[n] = dAddr
                    if (dType != "") typeOf[dAddr] = dType
                }
                dName = ""; dAddr = ""; dVid = ""; dPid = ""; dType = ""
            }
            # 1. Datei: system_profiler SPBluetoothDataType
            FNR == NR {
                t = trim($0); if (t == "") next
                match($0, /^ */); ind = RLENGTH
                if (t == "Connected:") { flush(); conn = 1; secInd = ind; devInd = 0; next }
                if (t ~ /:$/ && ind <= secInd) { flush(); conn = 0; next }
                if (!conn) next
                if (t ~ /:$/ && (devInd == 0 || ind == devInd)) { flush(); devInd = ind; dName = substr(t, 1, length(t) - 1); next }
                if (ind > devInd) {
                    if (t ~ /^Address:/) { a = trim(substr(t, 9)); gsub(/-/, ":", a); dAddr = toupper(a) }
                    else if (t ~ /^Vendor ID:/) dVid = hex(t)
                    else if (t ~ /^Product ID:/) dPid = hex(t)
                    else if (t ~ /^Minor Type:/) dType = trim(substr(t, 12))
                }
                next
            }
            # 2. Datei: CBPowerSource-Zeilen
            {
                if (!started) { flush(); started = 1 }
                line = $0
                if (!match(line, /, Battery [+-]?[0-9]+%/)) next
                b = substr(line, RSTART + 10, RLENGTH - 11); st = "?"
                if (b ~ /^[+-]/) { st = substr(b, 1, 1); b = substr(b, 2) }
                lvl = b + 0; if (lvl > 100) next
                name = ""; p = index(line, " Nm \047")
                if (p > 0) { r = substr(line, p + 5); q = index(r, "\047, "); if (q == 0) q = index(r, "\047"); if (q > 0) name = substr(r, 1, q - 1) }
                vid = ""; pid = ""; typ = ""
                if (match(line, /, VID 0[xX][0-9A-Fa-f]+/)) vid = hex(substr(line, RSTART, RLENGTH))
                if (match(line, /, PID 0[xX][0-9A-Fa-f]+/)) pid = hex(substr(line, RSTART, RLENGTH))
                if (match(line, /, AcCa [^,]+/)) typ = trim(substr(line, RSTART + 7, RLENGTH - 7))
                v = tolower(vid ":" pid); n = tolower(name); mac = ""
                if (vid != "" && pid != "" && ((v ":" n) in byVPN)) mac = byVPN[v ":" n]
                else if (vid != "" && pid != "" && (v in byVP)) mac = byVP[v]
                else if (n != "" && (n in byName)) mac = byName[n]
                if (mac == "") next
                if (mac in typeOf) typ = typeOf[mac]
                if (typ == "Headphone") typ = "Headphones"
                if (!(mac in seen)) { seen[mac] = 1; order[++cnt] = mac }
                out[mac] = sprintf("{\"time\": \"%s\", \"vid\": \"%s\", \"pid\": \"%s\", \"type\": \"%s\", \"mac\": \"%s\", \"name\": \"%s\", \"level\": %d, \"status\": \"%s\"}", $1 "T" $2, vid, pid, esc(typ), mac, esc(name), lvl, st)
            }
            END { for (i = 1; i <= cnt; i++) print out[order[i]] }
        ' <(echo "$btData") <(echo "$cbData")
    fi

    devData=`echo "$data"|grep -E "statedump: 0x001A Characteristic Value|statedump: 0x001D Characteristic Value"|grep -o "\[[A-z0-9 ]*\]"|sed 's/\[ //g;s/ \]//g'|awk '{if (NR%2==1) {line=$0} else {print line, $0}}'|awk 'length($0) == 23'`
    times=`echo "$data"|grep -E "statedump: 0x001D Characteristic Value"|awk '{print $1"T"$2}'`
    if [ `echo "$devData"|wc -l` = `echo "$times"|wc -l` ];then
        load_bt_data
        for i in `paste -d ' ' <(echo "$times") <(echo "$devData")`
        do
            if [ `echo $i|wc -w|tr -d " "` = "9" ];then
                time=`echo $i|awk '{print $1}'`
                batt=`echo $i|awk '{print "0x"$NF}'`
                vid=`echo $i|awk '{print "0x"$4$3}'`
                pid=`echo $i|awk '{print "0x"$6$5}'`
                name=`echo "$btData"|grep -B3 $pid|sed -n '1p'|sed 's/^ *//g;s/:$//g'`
                type=`echo "$btData"|grep -A5 $pid|grep "Minor Type: "|sed 's/^ *Minor Type: //g'`
                mac=`echo "$btData"|grep -B2 $pid|sed -n '1p'|sed 's/^ *Address: //g;s/:$//g'`
                echo "{\"time\": \"$time\", \"vid\": \"$vid\", \"pid\": \"$pid\", \"type\": \"$type\", \"mac\": \"$mac\", \"name\": \"$name\", \"level\": $(($batt)), \"status\": \"?\"}"
            fi
        done
    fi
else
    syslog=$1
    type=$2
    id=$3
    
    data=`$syslog $type -u $id --process SpringBoard -m '"Accessory Category" = Pencil;' -T SpringBoard`
    batt=`echo "$data"|grep "Current Capacity"|grep -o "[0-9]*"|sed -n '$p'`
    stat=`echo "$data"|grep "Is Charging"|grep -o "[0-9]*"|sed -n '$p'`
    model=`echo "$data"|grep "Product ID"|grep -o "[0-9]*"|sed -n '$p'`
    vendor=`echo "$data"|grep "Vendor ID"|grep -v Source|grep -o "[0-9]*"|sed -n '$p'`
    if [ x"$vendor" = "x76" ]; then vendor="Apple"; else vendor="Other"; fi
    
    #data=`$syslog $type -u $id -m 'name = Pencil' --process SpringBoard -T SpringBoard|tr ';' '\n'`
    #batt=`echo "$data"|grep "percentCharge ="|grep -o "[0-9]*"|sed -n '$p'`
    #stat=`echo "$data"|grep "charging ="|tr -d " "|sed 's/charging=//g'|sed -n '$p'`
    #model=`echo "$data"|grep "productIdentifier ="|grep -o "[0-9]*"|sed -n '$p'`
    #vendor=`echo "$data"|grep "vendor ="|tr -d " "|sed 's/vendor=//g'|sed -n '$p'`
    #if [ x"$stat" = "xYES" ]; then stat=1; else stat=0; fi
    echo "{\"level\": $batt, \"status\": $stat, \"model\": \"$model\", \"vendor\": \"$vendor\"}"
fi
