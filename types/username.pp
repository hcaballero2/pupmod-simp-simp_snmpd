# @summary The name of one SNMPv3 user
#
# The name is written, unquoted, on the `createUser` line that snmpd reads, so
# it can't hold whitespace or a double quote, and a leading `#` would start a
# comment. Any other character is accepted, as it was by earlier releases.
type Simp_snmpd::Username = Pattern[/\A[^\s"#][^\s"]*\z/]
