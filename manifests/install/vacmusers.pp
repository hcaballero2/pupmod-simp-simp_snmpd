# @summary Create v3 users from user hash
#
# @param daemon
#   The daemon that the users is meant to access.
class simp_snmpd::install::vacmusers (
  Enum['snmpd','snmptrapd'] $daemon = 'snmpd'
) {
  assert_private()

  $simp_snmpd::v3_users_hash.each |String $username, Optional[Hash] $settings| {
    if $settings {
      $_authpass = $settings['authpass'] ? {
        Variant[Undef, Enum['undef','UNDEF']] => simplib::passgen("snmp_auth_${username}"),
        default                               => $settings['authpass'],
      }
      $_privpass = $settings['privpass'] ? {
        Variant[Undef, Enum['undef','UNDEF']] => simplib::passgen("snmp_priv_${username}"),
        default                               => $settings['privpass'],
      }
      $_authtype = $settings['authtype'] ? {
        undef   => $simp_snmpd::defauthtype,
      default => $settings['authtype'] }
      $_privtype = $settings['privtype'] ? {
        undef   => $simp_snmpd::defprivtype,
      default => $settings['privtype'] }

      unless $_privtype in $simp_snmpd::supported_privtypes {
        fail("simp_snmpd:  failed to create user ${username}.  privtype is set to '${_privtype}', which net-snmp does not support on this system.  Use one of ${join($simp_snmpd::supported_privtypes, ', ')} (simp_snmpd::supported_privtypes).")
      }

      snmp::snmpv3_user { $username:
        authpass => $_authpass,
        authtype => $_authtype,
        privtype => $_privtype,
        privpass => $_privpass,
        daemon   => $daemon
      }
    }
  }
}
