#!/usr/bin/env bash

# efoswn xrhsimopoioume to ISBN kai gia thn anazhthsh enos vivliou 
# kai gia thn tropopoihsh enos pediou tou to pedio auto krinetai anagaio 
# kai den mporei na einai keno

DEF_FILE="books.csv"
TMP_CTL=""
CURR_FILE=""
CTL_LOADED=0

# otan dhmiourgoume to temp vazoume 3 tuxaious xarakthres gia na mhn exoume error otan ksanaxrhsimopoihsoume thn sunarthsh
create_temp_file() {
    TMP_CTL=$(mktemp /tmp/books_ctl.XXX) || {
        echo "Σφάλμα δημιουργίας προσωρινού αρχείου" >&2
        exit 1
    }
}

# gia na leitourgisoun oi leitourgies 2-5 prepei na exei prohghthei h fortwsh enos katalogou
is_loaded() {
    if [[ "$CTL_LOADED" -ne 1 ]]; then
        echo "Δεν έχει επιλεχθεί κάποιος κατάλογος. Επιλέξτε πρώτα [1]."
        return 1
    fi 
    return 0
}

validate_isbn() {
    local isbn="$1"

    if [[ -z "$isbn" ]]; then
        echo "Το ISBN δεν μπορεί να είναι κενό."
        return 1
    fi 

    if [[ ! "$isbn" =~ ^[0-9Xx-]+$ ]]; then
        echo "Μη έγκυρο ISBN."
        return 1
    fi 

    return 0
}

# [1]
# an dwthei lathos filepath epistrefei sto menu
load_catalog() {
    local filepath 

    read -r -p "Εισάγετε το filepath: " filepath
    filepath="${filepath:-$DEF_FILE}"

    if [[ ! -f "$filepath" ]]; then
        echo "Το αρχείο '$filepath' δεν υπάρχει."
        return 1
    fi 

    if [[ ! -r "$filepath" ]]; then
        echo "Δεν έχετε δικαιώματα ανάγνωσης για το '$filepath'."
        return 1
    fi 

    local check_field_un
    check_field_un=$(awk -F";" '
        {
            num_of_fields = NF 
            num_of_rows = NR
        }
        num_of_fields == 0 {next}
        num_of_fields !=7 {
            print "Στην γραμμή " num_of_rows "βρέθηκαν " num_of_fields " αντί για 7."
            exit 1
        }
        num_of_rows == 1 && $1 == "ISBN" { next }
        {
            if ($1 ~ /^[[:space:]]*$/) {
                print "Στην γραμμή  " num_of_rows " το ISBN είναι κενό."
                exit 3
            }
            if (seen[$1]++) {
                print "Στην γραμμή  " num_of_rows " βρέθηκε διπλότυπο ISBN: " $1
                exit 2
            }
        }
    ' "$filepath"
    )   

    local status=$?
    if [[ "$status" -ne 0 ]]; then
        echo "Σφάλμα επικύρωσης καταλόγου: $check_field_un"
        return 1
    fi

    # Αντιγραφή στο προσωρινό αρχείο
    if ! cp "$filepath" "$TMP_CTL"; then
        echo "Αδυναμία εγγραφής στο προσωρινό αρχείο."
        return 1
    fi

    CURR_FILE="$filepath"
    CTL_LOADED=1
    echo "Επιτυχής φόρτωση του '$CURR_FILE'."
}

# [2] 
show_book() {
    is_loaded || return 1

    local isbn
    read -r -p "Δώστε το ISBN του βιβλίου: " isbn
    validate_isbn "$isbn" || return 1

    local result
    result=$(awk -F";" -v target="$isbn" '
        $1 "" == target && $1 != "ISBN" {
            found = 1
            print "------------------------------------------"
            print "ISBN          : " $1
            print "Τίτλος        : " $2
            print "Συγγραφέας    : " $3
            print "Έτος          : " $4
            print "Κατηγορία     : " $5
            print "Διαθεσιμότητα : " $6
            print "Τιμή          : " $7
            print "------------------------------------------"
            exit 0
        }
        END {
            if (!found) exit 1
        }
    ' "$TMP_CTL")

    if [[ $? -ne 0 ]]; then
        echo "Δεν βρέθηκε βιβλίο με ISBN: $isbn"
        return 1
    fi
    echo "$result"
}

update_book() {
    is_loaded || return 1

    local isbn
    read -r -p "Δώστε το ISBN του βιβλίου: " isbn
    validate_isbn "$isbn" || return 1

#take and validate the changing field
    local field
    while true; do
        read -r -p "Δώσε το πεδίο που θέλετε να τροποποιηθεί: " field

        case "$field" in
            1|[Ii][Ss][Bb][Nn])
                echo "Δεν μπορείς να τροποποιήσεις αυτό το πεδίο."
                field=0
                ;;
            2|[Ττ][Ίί][Ττ][Λλ][Οο][Σς])
                field=2
                break
                ;;
            3|[Σσ][Υυ][Γγ][Γγ][Ρρ][Αα][Φφ][Έέ][Αα][Σς])
                field=3
                break
                ;;
            4|[Έέ][Ττ][Οο][Σς])
                field=4
                break
                ;;
            5|[Κκ][Αα][Ττ][Ηη][Γγ][Οο][Ρρ][Ίί][Αα])
                field=5
                break
                ;;
            6|[Δδ][Ιι][Αα][Θθ][Εε][Σσ][Ιι][Μμ][Όό][Ττ][Ηη][Ττ][Αα])
                field=6
                break
                ;;
            7|[Ττ][Ιι][Μμ][Ήή])
                field=7
                break
                ;;
            *)
                echo "Μη έγκυρη επιλογή. Επιλέξτε 2-7."
                ;;
        esac
    done

#take take and validate new value
    local change
    while true; do
        read -r -p "Δώσε την αλλαγμένη τιμή: " change
        if [[ -n "$change" && "$change" != *";"* ]]; then
            break
        fi
        echo "Η τιμή δεν μπορεί να περιέχει ';' ή να είναι κενή."
    done

#print old, change and print new value
     if ! awk -F";" -v OFS=';'\
    -v colnum="$field" \
    -v newValue="$change" \
    -v target="$isbn" \
    -v file="$TMP_CTL" '
    { sub(/\r$/, "") }
    $1 "" == target {
    print "Παλιά τιμή: " $colnum
    $colnum = newValue
    print "Νέα τιμή: " $colnum
    found = 1
    }
    { lines[NR] = $0 }
    END {
        if (!found) exit 1
        for(i=1;i<=NR;i++)
        print lines[i] >file
    }
    ' "$TMP_CTL" ; then
        echo "Αδυναμία εγγραφής στο προσωρινό αρχείο."
        return 1
    fi
}

view_catalog() {
    is_loaded || return 1

    column -t -s ";" "$TMP_CTL" | less -S
}


save_catalog () {
	is_loaded || return 1

	local targetpath 
	local awnser

#zhtame filepath me default to DEF_FILE
	read -r -p "Εισάγετε το filepath για αποθήκευση: " targetpath
	targetpath="${targetpath:-$DEF_FILE}"

#theloume na dwsei arxeio o xrhsths, na einai morfhs .csv
	if [[ -d "$targetpath" ]]; then
		echo "Το  '$targetpath'  αφορά φάκελο, όχι αρχείο." >&2
		return 1
	fi 

#an yparxei to file, epivevaiwnoume oti tha ginei replaced
	if [[ -e "$targetpath" ]]; then
  	      read -r -p "Επιθυμείτε αυτό το αρχείο να αντικατασταθεί με την τρέχουσα κατάσταση του καταλόγου; (y/n): " awnser
		case "$awnser" in
			[Yy])
			   echo "Πατήθηκε ναι." ;;
			*)
			   echo "Η αποθήκευση ακυρώθηκε."
			   return 0
			   ;;
		esac
	fi 

	local targetdir tmp_copytosave
#kratame ton fakelo poy sto targetdir
	targetdir="$(dirname "$targetpath")"
	
	if [[ ! -d "$targetdir" ]]; then
		echo "Ο φάκελος '$targetdir' δεν υπάρχει." >&2
		return 1
	fi

	if [[ ! -w "$targetdir" ]]; then
		echo "Δεν υπάρχει δικαίωμα εγγραφής στον φάκελο '$targetdir'." >&2
        return 1
	fi

	tmp_copytosave="$(mktemp "${targetdir}/.books_save.XXX")" || {
		echo "Σφάλμα δημιουργίας προσωρινού αρχείου αποθήκευσης." >&2
		return 1
	}

#diagrafoyme to temp file se periptwsh poy den ginei antigrafei twn data swsta
	if ! cp "$TMP_CTL" "$tmp_copytosave" || ! mv -f "$tmp_copytosave" "$targetpath"; then rm -f "$tmp_copytosave";
        echo "Δεν ήταν δυνατή η αποθήκευση στο '$targetpath'." >&2
        return 1
	fi

CURR_FILE="$targetpath"
echo "Επιτυχής αποθήκευση στο '$CURR_FILE'."

}

cleanup_and_exit() {
	local code="${1:-0}"

	if [[ -n "${TMP_CTL:-}" && -e "$TMP_CTL" ]]; then 
		rm -f "$TMP_CTL"
	fi

	echo "Γίνεται έξοδος από το πρόγραμμα, byebye!"
	exit "$code"

}

trap 'cleanup_and_exit 130' INT TERM
# ^^se periptwsh poy ginei kill h kapoios kanei cntr c to pianei gia na kleisei asfalws

main() {
    create_temp_file
    local choice
    while true; do
        echo ""
        echo "-----------------------------------------"
        echo "      Διαχείριση Καταλόγου Βιβλίων"
        echo "-----------------------------------------"
        echo "[1] Φόρτωση καταλόγου βιβλίων"
        echo "[2] Αναζήτηση & προβολή βιβλίου με ISBN"
        echo "[3] Τροποποίηση πεδίου βιβλίου"
        echo "[4] Σελιδοποιημένη προβολή καταλόγου"
        echo "[5] Αποθήκευση καταλόγου σε αρχείο"
        echo "[6] Έξοδος"
        read -r -p "Επιλογή: " choice

        case "$choice" in
            1) load_catalog ;;
            2) show_book ;;
            3) update_book ;;
            4) view_catalog ;;
            5) save_catalog ;;
            6) cleanup_and_exit ;;
            *) echo "Μη έγκυρη επιλογή. Επιλέξτε 1–6." ;;
        esac
    done
}

main
