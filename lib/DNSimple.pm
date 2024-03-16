package DNSimple;

# http://perldoc.perl.org/perlmod.html#Perl-Modules

use strict;
use LWP;
use JSON;
use Carp;

BEGIN {
        use Exporter ();
        our($VERSION, @ISA, @EXPORT, @EXPORT_OK, %EXPORT_TAGS);

        $VERSION = sprintf "%d.%03d", q$Revision: 1.0 $ =~ /(\d+)/g;

        @ISA = qw/Exporter/;
        @EXPORT  = qw//; # &this &that
        %EXPORT_TAGS = ( ); # TAG => [qw/name1 name2/],

        @EXPORT_OK;
}

our @EXPORT_OK;
our $debug;

=head1 NAME

DNSimple - A perl module that facilitates interaction with the DNS Simple API

=head1 SYNOPSIS

The module has methods that interact with the DNS Simple API in order to manipulate items in your account.

    # instantiate the object
    my $dnsimple = DNSimple->new;

    # get the config from the default places
    $dnseimply->getConfig();

    # get the config from a specific file (only)
    $dnseimply->getConfig('/path/to/some/file.conf');

    # check if a domain is in your account
    $dnsimple->domainIsInAccount('example.com');

More examples in the cunningly named L<EXAMPLES> section...

=head1 METHODS

Methods available in the module:

 new
 getConfig

=over

=item B<new> - Instantiates the object.

    my $dnsimple = DNSimple->new();

=back

=cut

sub new {
        my $class = shift;
        my $self = { };
        bless $self, $class;
        return $self;
}

=over

=item B<getConfig> - Loads the configuration from the configuration file.

Configuration file name can be passed in as a parameter, or the module will work through the following defaults:

=over

=item * /etc/dnsimple.conf

=item * /usr/local/etc/dnsimple.conf

=item * ~/.dnsimplerc

=back

=back

=cut

sub getConfig {
	my $self = shift;
	my $configFile = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $config;
	my @configs;
	if($configFile) {
		print "$_cursub :: Loading config from $configFile as passed in...\n" if $self->debug;
		@configs = $configFile;
	} else {
		@configs = qw|/etc/dnsimple.conf /usr/local/etc/dnsimple.conf ~/.dnsimplerc|;
	}
	print "$_cursub :: config files: ".join(", ", @configs)."\n" if $self->debug;
	for(@configs) {
		my $c = $_;
		if(-f $c) {
			if(open(C, $c)) {
				print "$_cursub :: Loading config from $c\n" if $self->debug;
				while(<C>) {
					next if m/^\s*#/;
					if(m/^(.*?)\s+(.*?)$/) {
						my($key, $val) = ($1, $2);
						print "$_cursub :: Setting configuration option $key to value $val\n" if $self->debug;
						$self->config($key => $val) unless $self->config($key);
					}
				}
				close C;
			} else {
				my $err = $!;
				$self->errorstring("config load from $c failed: $err\n");
			}
		}
	}
	# TODO: maybe we could just check and warn here, given a script could
	# $dnsimple->config('endpoint', 'https://some.api.endpoint/etc');
	# although that could be done *ahead* of calling getConfig...
	croak "no endpoint in config file(s)\n" unless $self->config('endpoint');
	croak "no apikey in config file(s)\n" unless $self->config('apikey');
	croak "no account in config file(s)\n" unless $self->config('account');
}

=over

=item B<get> - Constructs the GET and calls _request.

Takes a single paramter, that being the string URL to be appended to the endpoint/:account/ base URL

=back

=cut

sub get {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $url = shift || croak "$_cursub :: expected a URL to be passed in\n";
	my $endpoint = $self->{config}->{endpoint};
	my $account = $self->{config}->{account};
	print "$_cursub :: Constructing GET for $endpoint/$account/$url\n" if $self->debug;
	my $req = HTTP::Request->new(GET => "$endpoint/$account/$url");
	return $self->_request($req);
}

=over

=item B<post> - Constructs the POST with optional payload data and calls _request

Takes two parameters:

=over

=item * URL string to be appended to the base url to be called

=item * JSON (optional) to be added to the POST as payload data

=back

=back

=cut

sub post {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $url = shift || croak "$_cursub :: expected a URL to be passed in\n";
	my $json = shift;
	my $endpoint = $self->{config}->{endpoint};
	my $account = $self->{config}->{account};
	print "$_cursub :: Constructing POST for $endpoint/$account/$url\n" if $self->debug;
	my $req = HTTP::Request->new(POST => "$endpoint/$account/$url");
	print "$_cursub :: POST JSON is [$json]\n" if $self->debug;
	$req->content($json) if $json;
	return $self->_request($req);
}

=over

=item B<delete> - Constructs the DELETE and calls _request.

Takes a single paramter, that being the string URL to be appended to the endpoint/:account/ base URL

=back

=cut

sub delete {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $url = shift || croak "$_cursub :: expected a URL to be passed in\n";
	my $endpoint = $self->{config}->{endpoint};
	my $account = $self->{config}->{account};
	print "$_cursub :: Constructing DELETE for $endpoint/$account/$url\n" if $self->debug;
	my $req = HTTP::Request->new(DELETE => "$endpoint/$account/$url");
	return $self->_request($req, 'code');
}

=over

=item B<_request>

Private internal method that sends the request to the API endpoint and handles the returned response.

The method takes two parameters:

=over

=item * The request object, which should be a L<HTTP::Request> object

=item * An optional return format, defaulting to json, pass anything else to just receive the object

=back

Failure will return undef and place the failure details ready to be retrieved using the requestFailure methods

=back

=cut

sub _request {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $req = shift || croak "$_cursub :: expected a HTTP::Request object to be passed in\n";
	my $ret = shift || 'json';
	my $ua = LWP::UserAgent->new;
	$ua->default_header('Authorization' => 'Bearer '.$self->config('apikey'));
	$ua->default_header('Accept' => 'application/json');
	$ua->default_header('Content-Type' => 'application/json');


	print "$_cursub :: Sending request to API endpoint\n" if $self->debug;
	my $res = $ua->request($req);

	# TODO: add pagination handling
	# TODO: add better error handling; DNSimple's API docs are thorough in the errors/error states that will be returned.
	#       see: https://developer.dnsimple.com/v2/#errors

	print "$_cursub :: API result code ".$res->code."\n" if $self->debug;

	if($res->is_success) {
		print "$_cursub :: Request success; returning $ret\n" if $self->debug;
		return decode_json($res->decoded_content) if $ret eq 'json';
		return $res->decoded_content if $ret eq 'content';
		return $res->code if $ret eq 'code';
		return 1;
	}
	else {
		my $data = decode_json($res->decoded_content);
		$data->{'_request'}->{'_response'} = $res;
		$self->{'_request_fail'} = $data;
		return undef;
	}
}

=over

=item B<requestFailure> - returns the request failure object

This is the entire returned object, plus the HTTP response object

=back

=cut

sub requestFailure {
	my $self = shift;
	return $self->{'_request_fail'};
}

=over

=item B<requestFailureResponseCode> - the response code from a request failure

The equivalent of $response->code from L<HTTP::Response>

=back

=cut

sub requestFailureResponseCode {
	my $self = shift;
	return $self->{'_request_fail'}->{'_request'}->{'_response'}->code;
}

=over

=item B<requestFailureResponseMessage> - the response message from a request failure

The equivalent of $response->message from L<HTTP::Response>

=back

=cut

sub requestFailureResponseMessage {
	my $self = shift;
	return $self->{'_request_fail'}->{'_request'}->{'_response'}->message;
}

=over

=item B<requestFailureResponseStatusLine> - the response status line from a request failure

The equivalent of $response->status_line from L<HTTP::Response>

=back

=cut

sub requestFailureResponseStatusLine {
	my $self = shift;
	return $self->{'_request_fail'}->{'_request'}->{'_response'}->status_line;
}

=over

=item B<requestFailureMessage> - the message returned from the API

See examples at L<https://developer.dnsimple.com/v2/#errors>

=back

=cut

sub requestFailureMessage {
	my $self = shift;
	return $self->{'_request_fail'}->{'message'};
}

=over

=item B<requestFailureErrors> - the errors returned from the API

Returned as returned from the API as a hash of key:value pairs.

See examples at L<https://developer.dnsimple.com/v2/#errors>

=back

=cut

sub requestFailureErrors {
	my $self = shift;
	return $self->{'_request_fail'}->{'errors'};
}

=over

=item B<requestFailureErrorsStrings> - the errors returned from the API

Returned as returned from the API as an array of strings

See examples at L<https://developer.dnsimple.com/v2/#errors>

=back

=cut

sub requestFailureErrorsStrings {
	my $self = shift;
	my $errors = $self->requestFailureErrors();
	my $return;
	for my $k (keys %$errors) {
		push @$return, "$k: $errors->{$k}";
	}
	return $return;
}

=over

=item B<errorstring> - errorstring available when some methods fail, as documented

=back

=cut

sub errorstring {
	my $self = shift;
	my $string = shift;
	$self->{_errorstring} = $string if $string;
	return $self->{_errorstring};
}

=over

=item B<debug> - get or set the debug state

Takes a single optional paramter. If supplied, sets the debug value.

Always returns the current debug value.

=back

=cut

sub debug {
	my $self = shift;
	my $value = shift;
	if($value) {
		return $self->config('debug', $value);
	} else {
		return $self->config('debug');
	}
}

=over

=item B<config> - get or set a config variable

Takes two optional paramters.

If none supplied, returns the config as a hashref.

If a parameter name is supplied only, the current value is returned.

If a parameter name and a value are supplied, the value is set and the new value returned.

=back

=cut

sub config {
	my $self = shift;
	my $item = shift;
	my $value = shift;
	unless($item) {
		return $self->{config};
	}
	if($value) {
		$self->{config}->{$item} = $value;
		return $value;
	}
	return $self->{config}->{$item} if exists $self->{config}->{$item};
	return undef;
}

=over

=item B<domainIsInAccount> - check if a domain is in the account

Takes a single parameter, that being the domain to be checked.

Gets the domain list and cycles through to see if the domain is in the list.

=back

=cut

sub domainIsInAccount {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $domain = shift || croak "$_cursub :: expected a domain to be passed in\n";;
	my $data = $self->domainList();
	for my $d (@{$data}) {
		print "$_cursub :: domain: ".$d->{name}."\n" if $debug > 1;
		if($domain eq $d->{name}) {
			print "$_cursub :: found domain $domain in account\n" if $debug;
			return 1;
		}
	}
	return undef;
}

=over

=item B<domainList> - return domain information

Returns the data hashref from the API.

Optional parameter facilitates filtering this to just that domain, otherwise all domains in the account are returned.

=back

=cut

sub domainList {
	my $self = shift;
	my $domain = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $url;
	if($domain) {
		$url = "domains/$domain";
	} else {
		$url = "domains";
	}
	print "$_cursub :: calling get for $url\n" if $self->debug;
	my $response = $self->get($url);
	return $response ? $response->{data} : $response;
}

=over

=item B<nsList> - list the NS records in the registry for the domain

Takes a single parameter, being the domain to be checked

=back

=cut

sub nsList {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $domain = shift || croak "$_cursub :: expected a domain to be passed in\n";
	print "$_cursub :: calling get for registrar/domains/$domain/delegation\n" if $self->debug;
	my $response = $self->get("registrar/domains/$domain/delegation");
	return $response ? $response->{data} : $response;
}

=over

=item B<dsList> - list the DS records in the registry for the domain

Takes a single parameter, being the domain to be checked

=back

=cut

sub dsList {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $domain = shift || croak "$_cursub :: expected a domain to be passed in\n";
	print "$_cursub :: calling get for domains/$domain/ds_records\n" if $self->debug;
	my $response = $self->get("domains/$domain/ds_records");
	return $response ? $response->{data} : $response;
}

=over

=item B<dsExist> - check if a given DS record exists for the domain

Takes two parameters:

=over

=item * The domain

=item * The keytag of the DS record to be checked

=back

=back

=cut

sub dsExist {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $domain = shift || croak "$_cursub :: expected a domain to be passed in\n";
	my $keytag = shift || croak "$_cursub :: expected a keytag to be passed in\n";
	print "$_cursub :: Checking for existance of DS record with keytag $keytag in domain $domain\n" if $self->debug;
	my $dsrecords = $self->dsList($domain);
	for my $dsrecord (@$dsrecords) {
		return $dsrecord->{id} if $dsrecord->{keytag} eq $keytag;
	}
	return undef;
}

=over

=item B<dsAdd> - add a DS record to a domain

Takes two parameters:

=over

=item * The domain

=item * a Net::DNS::RR::DS object for the DS to be added

=back

Method will check for the existence of the DS in the account before adding and return undef if found.

The errorstring can be retrieved with the L<errorstring> method.

Success returns the data object from the API return.

=back

=cut

sub dsAdd {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $domain = shift || croak "$_cursub :: expected a domain to be passed in\n";
	my $dsrr = shift || croak "$_cursub :: expected a Net::DNS::RR::DS object to be passed in\n";
	print "$_cursub :: Checking for existence of DS record with keytag ".$dsrr->keytag." in domain $domain\n" if $self->debug;
	if($self->dsExist($domain, $dsrr->keytag)) {
		$self->errorstring("addition of DS record failed; DS record for keytag ".$dsrr->keytag." already exists for domain $domain");
		return undef;
	}

	print "$_cursub :: DS with keytag ".$dsrr->keytag." not found in domain $domain. Constructing DS record from key...\n" if $self->debug;

	my $data;
	$data->{algorithm} = $dsrr->algorithm;
	$data->{digest} = $dsrr->digest;
	$data->{digest_type} = $dsrr->digtype;
	$data->{keytag} = $dsrr->keytag;
	my $json = encode_json($data);
	print "$_cursub :: JSON is [$json]\n" if $self->debug;
	my $r = $self->post("domains/$domain/ds_records", $json);
	return $r ? $r->{data} : $r;
}

=over

=item B<dsDelete> - delete a DS record from a domain

Takes two parameters:

=over

=item * The domain

=item * The keytag for the DS to be deleted

=back

Method will check for the existence of the DS in the account before adding and return undef if found.

The errorstring can be retrieved with the L<errorstring> method.

Success returns the 204 status code from the API call.

=back

=cut

sub dsDelete {
	my $self = shift;
	my $_cursub = (split(/::/,(caller(0))[3]))[-1];
	my $domain = shift || croak "$_cursub :: expected a domain to be passed in\n";
	my $keytag = shift || croak "$_cursub :: expected a keytag to be passed in\n";
	print "$_cursub :: Looking in registry for DS record with keytag $keytag in domain $domain\n" if $self->debug;
	my $dsRecordId = $self->dsExist($domain, $keytag);
	unless($dsRecordId) {
		print "$_cursub :: DS record with keytag $keytag not found in registry for domain $domain\n" if $self->debug;
		$self->errorstring("deletion of DS record failed; no DS record for keytag $keytag exists for domain $domain");
		return undef;
	}
	print "$_cursub :: DS record exists for keytag $keytag in domain $domain with id $dsRecordId\n" if $self->debug;
	my $r = $self->delete("domains/$domain/ds_records/$dsRecordId");
	return $r;
}

1;

__END__

=head1 DESCRIPTION

B<This module> provides a way to interact with the DNS Simple API

=head1 CAVEATS

Note that as this is DNS, and in the case of additions and deletions, are being made to the TLD registry via the registrar API, there may be a delay in
seeing the changes in the TLD depending on the mechanism and timing of updates.

If you're checking / troubleshooting updates, remember to check against the TLD authoritative servers, as there will almost certainly be a delay to seeing updates
due to caching in resolvers.

Note that methods are implemented as I need them.

Lastly, it's been a while since I wrote much perl, and especially a perl module. Hopefully this isn't awful, but if it is, sorry about that.

Offers to fix/improve it and/or train/coach me are welcome.

=head1 FILES

/etc/dnsimple.conf, /usr/local/etc/dnsimple.conf, ~/.dnsimplerc

=head1 EXAMPLES

=over 4

=item B<Get a list of domains in the account from the API>

    my $dnsimple = DNSimple->new();
    $dnsimple->getConfig('/path/to/config/file.conf');
    my $domains = $dnsimple->domainList();
    for my $domain (@{$domains}) {
        printf "%s\n", $domain->{name};
    }

=item B<Set a DS record for a domain in the relevant TLD>

    my $dnsimple = DNSimple->new();
    $dnsimple->getConfig();
    my $dsrr = Net::DNS::RR::DS->create($dnskeyrr, digtype => 'SHA-256');
    my $response = $dnsimple->dsAdd('example.com', $dsrr);
    if($response) {
        print "DS for keytag $keytag added with ID ".$response->{id}."\n";
    } else {
        warn "DS addition for keytag $keytag failed\nError: ".$dnsimple->errorstring()."\n";
    }

=back

=head1 SEE ALSO

DNS Simple API documentation: L<https://developer.dnsimple.com/v2/>

=head1 REPORTING BUGS

Bugs can be reported to the author via email, or, preferrably via the issues feature in the bitbucket repository.

L<https://bitbucket.org/karldyson/dnsimple>

=head1 AUTHOR

Karl Dyson, code@karld.uk

=head1 COPYRIGHT

Copyright (c)2024 Karl Dyson.

All rights reserved.

=cut

