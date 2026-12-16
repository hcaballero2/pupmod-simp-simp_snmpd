# @summary Set up snmp group/user if needed, and subsequently change permissions
#
# * Set defaults in snmp.conf
# * Disable v2 setup
#
class simp_snmpd::install {
  if $simp_snmpd::manage_snmpd_user or $simp_snmpd::manage_snmpd_group {
    include 'simp_snmpd::install::snmpduser'
  }

  unless $simp_snmpd::defprivtype in $simp_snmpd::supported_privtypes {
    fail("simp_snmpd:  Invalid default privacy type (simp_snmpd::defprivtype): ${simp_snmpd::defprivtype} is not supported by net-snmp on this system.  Use one of ${join($simp_snmpd::supported_privtypes, ', ')} (simp_snmpd::supported_privtypes).")
  }

  # Include directories for further configuration.  The last one wins, so put
  # user directory after simp, so they can include files to override, change,
  # and add to what simp creates.
  if $simp_snmpd::include_userdir {
    $_snmpd_config = [
      "includeDir ${simp_snmpd::simp_snmpd_dir}",
      "includeDir ${simp_snmpd::user_snmpd_dir}"
    ]

    file { $simp_snmpd::user_snmpd_dir:
      ensure  => 'directory',
      owner   => $simp_snmpd::service_config_dir_owner,
      group   => $simp_snmpd::service_config_dir_group,
      mode    => $simp_snmpd::service_config_dir_perms,
      require => File[$simp_snmpd::snmp_basedir]
    }
  }
  else {
    $_snmpd_config = [
      "includeDir ${simp_snmpd::simp_snmpd_dir}"
    ]
  }

  $_purge_options = $simp_snmpd::purge_simp_snmpd_dir ? {
    true    => { 'recurse' => true, 'purge' => true },
    default => {},
  }

  file { $simp_snmpd::simp_snmpd_dir:
    ensure  => 'directory',
    owner   => $simp_snmpd::service_config_dir_owner,
    group   => $simp_snmpd::service_config_dir_group,
    mode    => $simp_snmpd::service_config_dir_perms,
    require => File[$simp_snmpd::snmp_basedir],
    *       => $_purge_options,
  }

  if $simp_snmpd::manage_client {
    #set defaults for client in snmp.conf
    $_snmp_config = [
      "defVersion  ${simp_snmpd::version}",
      "defSecurityModel ${simp_snmpd::defsecuritymodel}",
      "defSecurityLevel ${simp_snmpd::defsecuritylevel}",
      "defAuthType ${simp_snmpd::defauthtype}",
      "defPrivType ${simp_snmpd::defprivtype}",
      "mibdirs /usr/share/snmp/mibs:${simp_snmpd::rsync_mibs_dir}/mibs",
    ]
  }
  else {
    # For some reason the snmp module only creates this directory if the
    # client is included.
    $_snmp_config = []
    file { $simp_snmpd::snmp_basedir:
      ensure => directory,
      owner  => $simp_snmpd::service_config_dir_owner,
      group  => $simp_snmpd::service_config_dir_group,
      mode   => $simp_snmpd::service_config_dir_perms
    }
  }

  $_autoupgrade = $simp_snmpd::package_ensure ? {
    'latest' => true,
    default  => false
  }
  # If the trap daemon is set to  be running then create the trap config dir
  # and add an include directive to the trap config file.
  if $simp_snmpd::trap_service_ensure != 'stopped' {
    $_snmptrapd_config = ["includeDir ${simp_snmpd::user_trapd_dir}"]

    file { $simp_snmpd::user_trapd_dir:
      ensure => 'directory',
      owner  => $simp_snmpd::service_config_dir_owner,
      group  => $simp_snmpd::service_config_dir_group,
      mode   => '0750'
    }
  } else {
    $_snmptrapd_config = []
  }

  # build the usm views, access lists, and groups from the hashes in hiera.
  $_viewlist   = simp_snmpd::viewlist($simp_snmpd::view_hash)
  $_grouplist  = simp_snmpd::grouplist($simp_snmpd::group_hash,$simp_snmpd::defsecuritymodel)
  $_accesslist = simp_snmpd::accesslist($simp_snmpd::access_hash,$simp_snmpd::defsecuritymodel,$simp_snmpd::defvacmlevel)

  # create the users
  class { 'simp_snmpd::install::vacmusers' :
    daemon => 'snmpd'
  }

  class { 'snmp':
    agentaddress             => $simp_snmpd::agentaddress,
    ensure                   => $simp_snmpd::ensure,
    autoupgrade              => $_autoupgrade,
    service_ensure           => $simp_snmpd::snmpd_service_ensure,
    service_enable           => $simp_snmpd::snmpd_service_startatboot,
    service_config_dir_owner => $simp_snmpd::service_config_dir_owner,
    service_config_dir_group => $simp_snmpd::service_config_dir_group,
    snmpd_options            => $simp_snmpd::snmpd_options,
    snmpd_config             => $_snmpd_config,
    service_config           => $simp_snmpd::service_config,
    service_config_perms     => $simp_snmpd::service_config_perms,
    service_config_dir_perms => $simp_snmpd::service_config_dir_perms,
    trap_service_config      => $simp_snmpd::trap_service_config,
    snmptrapd_config         => $_snmptrapd_config,
    trap_service_ensure      => $simp_snmpd::trap_service_ensure,
    trap_service_enable      => $simp_snmpd::trap_service_startatboot,
    snmptrapd_options        => $simp_snmpd::snmptrapd_options,
    do_not_log_tcpwrappers   => $simp_snmpd::do_not_log_tcpwrappers,
    manage_client            => $simp_snmpd::manage_client,
    snmp_config              => $_snmp_config,
    contact                  => $simp_snmpd::contact,
    location                 => $simp_snmpd::location,
    sysname                  => $simp_snmpd::sysname,
    services                 => $simp_snmpd::services,
    disable_authorization    => 'no',
    com2sec                  => [],
    com2sec6                 => [],
    accesses                 => $_accesslist,
    views                    => $_viewlist,
    groups                   => $_grouplist
  }
}
