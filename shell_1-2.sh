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
