# @summary Manage one setting line in a net-snmp configuration file, in place
#
# Declare it only for a parameter that is set: `undef` means "leave the line
# alone". A `value` of `absent` removes the line. Only the one line is touched,
# so the rest of the file, including anything the package or an administrator
# put there, stays as it is.
#
# @param path
#   The file to edit.
# @param key
#   The directive, or the variable name for the `shell` style.
# @param value
#   The value to write, or `absent` to remove the line.
# @param style
#   * `directive`: `key value`. Replaces each line for the same key in place,
#     whatever its case, because net-snmp reads directive names
#     case-insensitively and, for a single-valued directive, the last one wins.
#   * `unique`: like `directive`, but leaves exactly one line. Use it where a
#     repeated line is an error: snmpd refuses to start when `agentaddress`
#     names the same address twice. Lines for the key with another value are
#     removed, and the line is added if it is missing.
#   * `entry`: `key value` for a directive that can repeat (`includeDir`). It
#     adds or removes only the line with this value.
#   * `shell`: `key="value"`, for a sysconfig file.
#
define simp_snmpd::config::setting (
  Stdlib::Absolutepath                            $path,
  String[1]                                       $key,
  Variant[Integer, Simp_snmpd::Text]              $value,
  Enum['directive', 'unique', 'entry', 'shell']   $style = 'directive',
) {
  assert_private()

  $_key   = regexpescape($key)
  $_value = regexpescape(String($value))

  $_match = $style ? {
    'directive' => "^\\s*(?i:${_key})(\\s|\$)",
    'unique'    => "^\\s*(?i:${_key})\\s+${_value}\\s*\$",
    'entry'     => "^\\s*(?i:${_key})\\s+${_value}\\s*\$",
    default     => "^\\s*${_key}=",
  }

  $_line = $style ? {
    'shell' => "${key}=\"${value}\"",
    default => "${key} ${value}",
  }

  if $value == 'absent' {
    file_line { $title:
      ensure            => 'absent',
      path              => $path,
      match             => "^\\s*(?i:${_key})(\\s|=|\$)",
      match_for_absence => true,
      multiple          => true,
      require           => Package[$simp_snmpd::package_name],
    }
  }
  else {
    if $style == 'unique' {
      # Remove every line for this key that carries a different value ...
      file_line { "${title} stale":
        ensure            => 'absent',
        path              => $path,
        match             => "^\\s*(?i:${_key})\\s+(?!${_value}\\s*\$)",
        match_for_absence => true,
        multiple          => true,
        require           => Package[$simp_snmpd::package_name],
        before            => File_line[$title],
      }
    }

    file_line { $title:
      path     => $path,
      line     => $_line,
      match    => $_match,
      multiple => true,
      require  => Package[$simp_snmpd::package_name],
    }
  }
}
