BEGIN {
    print "  CATEGORY"
    print "  --------"
}
{
    printf "  %s\n\n", $1
    printf "  NAME\n  ----\n  %s\n\n", $2
    printf "  WHAT IT DOES\n  ------------\n  %s\n\n", $3
    print "  DETAILS"
    print "  -------"
}
