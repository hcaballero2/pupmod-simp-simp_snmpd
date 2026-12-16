require 'spec_helper'

describe 'simp_snmpd::firewall_list' do
  context 'With valid params' do
    it 'returns an array' do
      args = [ 'udp:161',
               'tcp:my.server.com',
               'tcp6:961',
               'udp6:[::1]:999',
               'udp6:[::1f::gg]:777',
               'dtlsudp:161',
               '192.168.33.4:666']
      retval = [
        ['udp', 161, 'ipv4'],
        ['tcp', 161, 'ipv4'],
        ['tcp', 961, 'ipv6'],
        ['udp', 777, 'ipv6'],
        ['udp', 161, 'auto'],
        ['udp', 666, 'ipv4'],
      ]
      is_expected.to run.with_params(args).and_return(retval)
    end

    # Each address is checked alone because the function drops duplicates.
    {
      'tls:my.server.com' => ['tcp', 10_161, 'auto'],
      'tlstcp:my.server.com' => ['tcp', 10_161, 'auto'],
      'tlstcp:my.server.com:9161' => ['tcp', 9161, 'auto'],
      'tls:9161' => ['tcp', 9161, 'auto'],
      'dtls:my.server.com' => ['udp', 10_161, 'auto'],
      'dtlsudp:my.server.com' => ['udp', 10_161, 'auto'],
      'dtls:my.server.com:9161' => ['udp', 9161, 'auto'],
      'dtlsudp6:my.server.com' => ['udp', 10_161, 'ipv6'],
      'tls:[2001:db8::1]' => ['tcp', 10_161, 'auto'],
      'tls:[2001:db8::1]:9161' => ['tcp', 9161, 'auto'],
      'dtls:[2001:db8::1]' => ['udp', 10_161, 'auto'],
      'ssh:[2001:db8::1]' => ['tcp', 22, 'auto'],
      'udp6:[2001:db8::1]' => ['udp', 161, 'ipv6'],
      'tls:192.0.2.1' => ['tcp', 10_161, 'auto'],
      'udp:192.0.2.1' => ['udp', 161, 'ipv4'],
      '192.0.2.1' => ['udp', 161, 'ipv4'],
    }.each do |address, rule|
      it "opens #{rule[1]}/#{rule[0]} for #{address}" do
        is_expected.to run.with_params([address]).and_return([rule])
      end
    end

    ['127.0.0.1', 'udp:127.0.0.1', 'tcp:localhost:161', 'udp6:[::1]'].each do |address|
      it "opens nothing for #{address}" do
        is_expected.to run.with_params([address]).and_return([])
      end
    end
  end
end
