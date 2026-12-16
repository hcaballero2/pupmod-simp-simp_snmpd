require 'spec_helper'

describe 'simp_snmpd' do
  shared_examples_for 'a structured module' do
    it { is_expected.to compile.with_all_deps }
    it { is_expected.to contain_class('simp_snmpd') }
    it { is_expected.to contain_class('simp_snmpd::install').that_comes_before('Class[simp_snmpd::config]') }
    it { is_expected.to contain_class('simp_snmpd::config') }
    it { is_expected.to create_service('snmpd').with_ensure('running') }
  end

  context 'supported operating systems' do
    on_supported_os.each do |os, os_facts|
      context "on #{os}" do
        let(:facts) { os_facts }

        context 'simp_snmp class without any parameters' do
          let(:expected) { File.read('spec/expected/default_access_usm_conf') }
          let(:params) { {} }

          it_behaves_like 'a structured module'
          it { is_expected.not_to contain_class('simp_snmpd::rsync') }
        end
        context 'install manifest with default parameters' do
          it { is_expected.to contain_class('simp_snmpd::install::vacmusers') }
          # install.pp
          it do
            is_expected.to contain_class('snmp').with(
              agentaddress: ['udp:127.0.0.1:161'],
              ensure: 'present',
              autoupgrade: 'false',
              service_ensure: 'running',
              service_enable: 'true',
              service_config_dir_owner: 'root',
              service_config_dir_group: 'root',
              service_config_perms: '0600',
              service_config_dir_perms: '0750',
              snmpd_config: ['includeDir /etc/snmp/simp_snmpd.d'],
              snmptrapd_config: [],
              trap_service_ensure: 'stopped',
              trap_service_enable: 'false',
              do_not_log_tcpwrappers: 'no',
              manage_client: 'false',
              snmp_config: [],
              views: [
                'systemview included .1.3.6.1.2.1.1',
                'systemview included .1.3.6.1.2.1.25.1.1',
                'iso1 included .1',
              ],
              groups: [
                'readonly_group usm snmp_ro',
                'readwrite_group usm snmp_rw',
              ],
              accesses: [
                'readonly_group "" usm priv exact systemview none none',
                'readwrite_group "" usm priv exact iso1 systemview none',
              ],
            )
          end
          it { is_expected.not_to contain_class('simp_snmpd::install::snmpduser') }
          it { is_expected.not_to contain_class('simp_snmpd::install::client') }
          it { is_expected.to create_file('/etc/snmp/simp_snmpd.d').with(ensure: 'directory').without(['recurse', 'purge']) }
          it { is_expected.not_to contain_file('/etc/snmp/snmpd.d') }
          it { is_expected.not_to contain_file('/etc/snmp/snmptrapd.d') }
        end
        context 'with purge_simp_snmpd_dir' do
          let(:params) { { purge_simp_snmpd_dir: true } }

          it { is_expected.to compile.with_all_deps }
          it { is_expected.to create_file('/etc/snmp/simp_snmpd.d').with(ensure: 'directory', recurse: true, purge: true) }
        end
        context 'with the trap service running' do
          let(:params) { { trap_service_ensure: 'running' } }

          it { is_expected.to compile.with_all_deps }
          it { is_expected.to create_file('/etc/snmp/snmptrapd.d').with(ensure: 'directory') }
          it { is_expected.to contain_class('snmp').with(snmptrapd_config: ['includeDir /etc/snmp/snmptrapd.d']) }
        end
        context 'with an unsupported SNMP version' do
          let(:params) { { version: 2 } }

          it { is_expected.to contain_notify('net-snmp version').with_message(%r{Snmp Version 2 not supported}) }
        end
        context 'config with default params' do
          it { is_expected.to contain_class('simp_snmpd::config::agent') }
          it { is_expected.to create_file('/etc/snmp/simp_snmpd.d/agent.conf') }
          it { is_expected.not_to contain_class('simp_snmpd::config::firewall') }
          it { is_expected.not_to contain_class('simp_snmpd::config::logging') }
        end
        context 'install/users with default parameters' do
          it do
            is_expected.to contain_snmp__snmpv3_user('snmp_ro').with(
              authtype: 'SHA',
              privtype: 'AES',
            )
          end
          it do
            is_expected.to contain_snmp__snmpv3_user('snmp_rw').with(
              authtype: 'SHA',
              privtype: 'AES',
            )
          end
        end

        context 'simp_snmp class with rsync on' do
          let(:params) do
            {
              rsync_dlmod: true,
              rsync_mibs: true,
              rsync_mibs_dir: '/etc/mibs_here',
              rsync_dlmod_dir: '/etc/dlmod_there',
              dlmods: ['mod1', 'mod2'],
            }
          end

          it_behaves_like 'a structured module'
          it { is_expected.to contain_class('simp_snmpd::config').that_comes_before('Class[simp_snmpd::rsync]') }
          it { is_expected.to contain_file('/etc/mibs_here') }
          it { is_expected.to contain_file('/etc/dlmod_there') }
          it do
            is_expected.to contain_file('/etc/snmp/simp_snmpd.d/dlmod.conf').with_content(
              "dlmod mod1 /etc/dlmod_there/dlmod/mod1.so\ndlmod mod2 /etc/dlmod_there/dlmod/mod2.so\n",
            )
          end
        end
        context 'with the deprecated system_info parameter set' do
          let(:params) { { system_info: false } }

          it { is_expected.to compile.with_all_deps }
        end
        context 'simp_snmp class with simp parameters set to true' do
          let(:params) do
            {
              firewall: true,
              syslog: true,
              logrotate: true,
            }
          end

          it_behaves_like 'a structured module'
          it { is_expected.to contain_class('simp_snmpd::config::firewall') }
          it { is_expected.to contain_class('simp_snmpd::config::logging') }
          it { is_expected.to create_rsyslog__rule__local('XX_snmpd') }
          it { is_expected.to create_logrotate__rule('snmpd') }
        end
        context 'with some parameters set' do
          let(:params) do
            {
              manage_client: true,
              include_userdir: true,
            }
          end

          it_behaves_like 'a structured module'
          it do
            is_expected.to contain_class('snmp').with(
              manage_client: 'true',
              snmp_config: [
                'defVersion  3',
                'defSecurityModel usm',
                'defSecurityLevel authPriv',
                'defAuthType SHA',
                'defPrivType AES',
                'mibdirs /usr/share/snmp/mibs:/usr/share/snmp/mibs',
              ],
            )
          end
          it do
            is_expected.to contain_file('/etc/snmp/snmpd.d').with(
              ensure: 'directory',
            )
          end
          it do
            is_expected.to contain_class('snmp').with(
              snmpd_config: [
                'includeDir /etc/snmp/simp_snmpd.d',
                'includeDir /etc/snmp/snmpd.d',
              ],
              manage_client: true,
            )
          end
        end
        context 'with manage users' do
          let(:params) do
            {
              snmpd_gid: 9999,
              snmpd_uid: 9999,
              manage_snmpd_user: true,
              manage_snmpd_group: true,
              service_config_dir_owner: 'snmp',
              service_config_dir_group: 'snmp',
            }
          end

          it { is_expected.to contain_class('simp_snmpd::install::snmpduser') }
          it { is_expected.to create_group('snmp') }
          it { is_expected.to create_user('snmp') }
          it do
            is_expected.to contain_class('snmp').with(
              service_config_dir_group: 'snmp',
              service_config_dir_owner: 'snmp',
            )
          end
        end
        context 'with a managed user and group that have different names' do
          let(:params) do
            {
              snmpd_gid: 9998,
              snmpd_uid: 9999,
              manage_snmpd_user: true,
              manage_snmpd_group: true,
              service_config_dir_owner: 'snmpuser',
              service_config_dir_group: 'snmpgroup',
            }
          end

          it { is_expected.to compile.with_all_deps }
          it { is_expected.to create_user('snmpuser').with(uid: 9999) }
          it { is_expected.to create_group('snmpgroup').with(gid: 9998) }
          it { is_expected.not_to contain_group('snmpuser') }
        end
        context 'with a user set to nothing' do
          let(:params) { { v3_users_hash: { 'snmp_ro' => :undef, 'snmp_rw' => {} } } }

          it { is_expected.to compile.with_all_deps }
          it { is_expected.not_to contain_snmp__snmpv3_user('snmp_ro') }
          it { is_expected.to contain_snmp__snmpv3_user('snmp_rw').with(authtype: 'SHA', privtype: 'AES') }
        end
        context 'with undef strings and a password that contains undef' do
          let(:params) do
            {
              v3_users_hash: {
                generated: { 'authpass' => 'undef', 'privpass' => 'UNDEF' },
                explicit: { 'authpass' => 'my-undef-password', 'privpass' => 'Passw0rdPassword' },
              },
            }
          end

          it { is_expected.to compile.with_all_deps }
          it { is_expected.not_to contain_snmp__snmpv3_user('generated').with_authpass('undef') }
          it { is_expected.not_to contain_snmp__snmpv3_user('generated').with_privpass('UNDEF') }
          it { is_expected.to contain_snmp__snmpv3_user('explicit').with_authpass('my-undef-password') }
        end
        context 'with Sensitive passwords' do
          let(:params) do
            {
              v3_users_hash: {
                secretuser: { 'authpass' => sensitive('Passw0rdPassword'), 'privpass' => sensitive('Passw0rdPassword') },
              },
            }
          end

          it { is_expected.to compile.with_all_deps }
          it { is_expected.to contain_snmp__snmpv3_user('secretuser').with_authpass(sensitive('Passw0rdPassword')) }
        end
        {
          'an unknown key' => [{ 'authpas' => 'Passw0rdPassword' }, %r{unrecognized key 'authpas'}],
          'a password shorter than 8 characters' => [{ 'authpass' => 'short' }, %r{parameter 'v3_users_hash'.*authpass}],
        }.each do |description, (settings, error)|
          context "with #{description} in the user hash" do
            let(:params) { { v3_users_hash: { baduser: settings } } }

            it { is_expected.to compile.and_raise_error(error) }
          end
        end
        context 'with SHA-256 and AES-256 as the defaults' do
          let(:params) do
            {
              manage_client: true,
              defauthtype: 'SHA-256',
              defprivtype: 'AES-256',
            }
          end

          it { is_expected.to compile.with_all_deps }
          it do
            is_expected.to contain_snmp__snmpv3_user('snmp_ro').with(
              authtype: 'SHA',
              privtype: 'AES',
            )
          end
          it do
            snmp_config = catalogue.resource('Class', 'snmp')[:snmp_config]
            expect(snmp_config).to include('defAuthType SHA-256', 'defPrivType AES-256')
          end
        end
        context 'with a user without authtype or privtype' do
          let(:params) do
            {
              defauthtype: 'SHA-256',
              defprivtype: 'AES-256',
              v3_users_hash: {
                newuser: {
                  authpass: 'Passw0rdPassword',
                  privpass: 'Passw0rdPassword',
                },
              },
            }
          end

          it { is_expected.to compile.with_all_deps }
          it do
            is_expected.to contain_snmp__snmpv3_user('newuser').with(
              authtype: 'SHA-256',
              privtype: 'AES-256',
            )
          end
          it { is_expected.to contain_file_line('create-snmpv3-user-newuser').with_line(%r{createUser newuser SHA-256 ".*" AES-256 ".*"}) }
        end
        context 'with SHA-256 and AES-256 in the user hash' do
          let(:params) do
            {
              v3_users_hash: {
                newuser: {
                  authtype: 'SHA-256',
                  privtype: 'AES-256',
                  authpass: 'Passw0rdPassword',
                  privpass: 'Passw0rdPassword',
                },
              },
            }
          end

          it { is_expected.to compile.with_all_deps }
          it do
            is_expected.to contain_snmp__snmpv3_user('newuser').with(
              authtype: 'SHA-256',
              privtype: 'AES-256',
            )
          end
        end
        context 'with AES-256 and the default SHA auth type' do
          let(:params) { { manage_client: true, defprivtype: 'AES-256' } }

          it { is_expected.to compile.with_all_deps }
          it do
            snmp_config = catalogue.resource('Class', 'snmp')[:snmp_config]
            expect(snmp_config).to include('defAuthType SHA', 'defPrivType AES-256')
          end
        end
        # Engine and keys as stored by net-snmp 5.9.1 for
        # `createUser <user> <authtype> "authpass123" AES-256 "privpass456"`.
        {
          'SHA' => ['0x9736aa91737c6d98d34d9bc214f1273fc0ae3b29', '0x445e237b2f3e6884865237ee48f94431dabf8583c99bba67122906bffccc9605'],
        }.each do |authtype, (authhash, privhash)|
          context "with an existing #{authtype}/AES-256 user in the user hash" do
            let(:facts) do
              os_facts.merge(
                snmpv3_user: {
                  'aes256user' => {
                    'engine' => '0x80001f88808cbaf97fabc71a6b00000000',
                    'authhash' => authhash,
                    'privhash' => privhash,
                  },
                },
              )
            end
            let(:params) do
              {
                v3_users_hash: {
                  aes256user: {
                    authtype: authtype,
                    privtype: 'AES-256',
                    authpass: 'authpass123',
                    privpass: 'privpass456',
                  },
                },
              }
            end

            it { is_expected.to compile.with_all_deps }
            it { is_expected.to contain_snmp__snmpv3_user('aes256user').with(authtype: authtype, privtype: 'AES-256') }
            it { is_expected.not_to contain_file_line('create-snmpv3-user-aes256user') }
          end
        end
        context 'with the deprecated fips parameter set' do
          let(:params) { { fips: true } }

          it { is_expected.to compile.with_all_deps }
        end
        context 'with MD5 as the default auth type' do
          let(:params) { { defauthtype: 'MD5' } }

          it { is_expected.to compile.and_raise_error(%r{parameter 'defauthtype' expects a match for Simp_snmpd::Authtype}) }
        end
        context 'with DES as the default priv type' do
          let(:params) { { defprivtype: 'DES' } }

          it { is_expected.to compile.and_raise_error(%r{parameter 'defprivtype' expects a match for Simp_snmpd::Privtype}) }
        end
        context 'with DES added to supported_privtypes' do
          let(:params) { { supported_privtypes: ['AES', 'DES'] } }

          it { is_expected.to compile.and_raise_error(%r{parameter 'supported_privtypes'.*expects a match for Simp_snmpd::Privtype}) }
        end
        { 'authtype' => 'MD5', 'privtype' => 'DES' }.each do |setting, value|
          context "with #{value} as #{setting} in the user hash" do
            let(:params) do
              {
                v3_users_hash: {
                  weakuser: {
                    setting => value,
                    'authpass' => 'Passw0rdPassword',
                    'privpass' => 'Passw0rdPassword',
                  },
                },
              }
            end

            it { is_expected.to compile.and_raise_error(%r{parameter 'v3_users_hash' entry 'weakuser' entry '#{setting}' expects a match for.*Enum.*got '#{value}'}) }
          end
        end
        context 'with AES-256 removed from supported_privtypes' do
          let(:params) do
            {
              defauthtype: 'SHA-256',
              defprivtype: 'AES-256',
              supported_privtypes: ['AES'],
            }
          end

          it { is_expected.to compile.and_raise_error(%r{defprivtype.*AES-256 is not supported by net-snmp on this system.*Use one of AES}) }
        end
      end
    end
  end
end
