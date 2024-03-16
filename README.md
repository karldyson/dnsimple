# DNSimple

## Introduction

A perl module to interact with DNS Simple's API

Also, a selection of scripts that use the module to acheive given functions.

So far, there are the following scripts accompanying the module:

* dnsimple-ns
* dnsimple-ds

## Installation

<pre>
perl Makefile.PL
make
make test
make install
</pre>

...well, you can <pre>make test</pre> at the moment, but there aren't any
because I didn't yet write any...

## Scripts

### dnsimple-ns

This script lists the NS records that the registry has listed for the domain.

They should, of course, align with the NS records you see if you query the TLD
nameservers directly.

However this script is looking at what the registry has via the registrar's API
and not looking in DNS.

To look in DNS, you'd need a query similar to this, to ensure you get the TLD's
delegation response rather than the authoritative server's response.

You can tell if you have the delegation as the NS records will be in the 
AUTHORITY section and not the ANSWER section. If the nameservers listed in the
RDATA of the NS records are in-bailiwick, the glue should also be present in 
the ADDITIONAL section.

    dig example.com ns @a.gtld-servers.com

The script doesn't implement the NS manipulation as I don't (yet?) need that as
I have/run my own nameservers. There may be more development here as and when
the DNS Simple API supports manipulation of their nameserver sets and/or glue.

### dnsimple-ds

This script facilitates the manipulation of the DS records for a given domain
within the TLD's zonefile.

In the case of adding, given you should not want to add a DS record for a key
that is not published, the script will use a nameserver, defaulting to
127.0.0.1, to query for the DNSKEYs for the domain.

It expects the server to either provide an authoritative response (setting AA)
or to conduct DNSSEC validation (setting AD). You should therefore trust the
server you set in the configuration.

I run this locally on the auth primary for my zones.

The script will then create the DS from the key and submit that to the API.

## Caveats

The features of the module, and accompanying scripts, are developed as my need
for the features comes along, and the features I need are available in the API.

## Bug Reporting

Please use the issues feature, or, of course, offer to contribute.

## Licence and Copyright

This code is Copyright (c) 2024 Karl Dyson.

All rights reserved.

## Warranty

There's no warranty that this code is safe, secure, or fit for any purpose.

I'm not responsible if you don't read the code, check its suitability for your
use case, and wake up to find it's eaten your cat...
