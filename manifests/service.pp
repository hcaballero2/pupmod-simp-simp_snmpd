# @summary Manage the snmpd and snmptrapd services, only when asked
#
# Every configuration resource notifies this class. With neither service
# parameter set it declares nothing, so a change is written to disk and the
# running daemon keeps its old configuration until an administrator restarts
# it.
#
class simp_snmpd::service {
  assert_private()

  if $simp_snmpd::snmpd_service_ensure =~ NotUndef or $simp_snmpd::snmpd_service_startatboot =~ NotUndef {
    service { 'snmpd':
      ensure     => $simp_snmpd::snmpd_service_ensure,
      enable     => $simp_snmpd::snmpd_service_startatboot,
      hasstatus  => true,
      hasrestart => true,
      require    => Package[$simp_snmpd::package_name],
    }
  }

  if $simp_snmpd::trap_service_ensure =~ NotUndef or $simp_snmpd::trap_service_startatboot =~ NotUndef {
    service { 'snmptrapd':
      ensure     => $simp_snmpd::trap_service_ensure,
      enable     => $simp_snmpd::trap_service_startatboot,
      hasstatus  => true,
      hasrestart => true,
      require    => Package[$simp_snmpd::package_name],
    }
  }
}
