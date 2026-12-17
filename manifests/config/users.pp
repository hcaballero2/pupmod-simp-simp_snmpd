# @summary Add, change or remove the SNMPv3 users in `v3_users_hash`
#
# Replaces `snmp::snmpv3_user`, which compared only the key hashes, so a
# change of authentication or privacy type with the same passwords was missed,
# and which declared snmpd's service, its sysconfig and its main configuration
# file for itself.
#
# When any user needs a change, snmpd is stopped, the lines are edited, and
# snmpd is started again if it was running.
#
class simp_snmpd::config::users {
  assert_private()

  $_known = $facts['snmpv3_user'] ? {
    Hash    => $facts['snmpv3_user'],
    default => {},
  }

  $_plans = $simp_snmpd::v3_users_hash.filter |$_user, $_settings| { $_settings =~ NotUndef }.reduce({}) |$_memo, $_pair| {
    $_memo + { $_pair[0] => simp_snmpd::user_plan($_pair[0], $_pair[1], $_known) }
  }

  # Users snmpd needs changed, which means it is stopped while they are.
  $_todo = $_plans.filter |$_user, $_plan| { $_plan['action'] != 'none' }

  # Users that are to be removed also lose any `createUser` line, whether or
  # not snmpd has the user yet: a line left in the file would bring the user
  # back at snmpd's next start.
  $_declare = $_plans.filter |$_user, $_plan| { $_plan['action'] != 'none' or $_plan['absent'] == true }

  unless $_declare.empty {
    file { '/var/lib/net-snmp/snmpd.conf':
      ensure  => 'file',
      owner   => 'root',
      group   => 'root',
      mode    => '0600',
      require => Package[$simp_snmpd::package_name],
    }

    $_declare.each |$_user, $_plan| {
      simp_snmpd::config::user { $_user:
        plan    => $_plan,
        require => File['/var/lib/net-snmp/snmpd.conf'],
      }
    }
  }

  unless $_todo.empty {
    exec { 'simp_snmpd stop snmpd':
      command => 'systemctl stop snmpd',
      onlyif  => 'systemctl is-active --quiet snmpd',
      path    => ['/bin', '/usr/bin', '/sbin', '/usr/sbin'],
      require => [Package[$simp_snmpd::package_name], File['/var/lib/net-snmp/snmpd.conf']],
    }

    # Start snmpd again only if it was stopped above, and only if this module
    # isn't told to keep it stopped.
    $_start = $simp_snmpd::snmpd_service_ensure ? {
      'stopped' => '/bin/true',
      default   => 'systemctl start snmpd',
    }

    exec { 'simp_snmpd start snmpd':
      command     => $_start,
      path        => ['/bin', '/usr/bin', '/sbin', '/usr/sbin'],
      refreshonly => true,
      subscribe   => Exec['simp_snmpd stop snmpd'],
    }
  }
}
