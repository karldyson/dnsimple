use ExtUtils::MakeMaker;

WriteMakefile(
	NAME		=> 'DNSimple',
	VERSION_FROM	=> 'lib/DNSimple.pm',
	AUTHOR		=> 'Karl Dyson (code@karld.uk)',
	ABSTRACT	=> 'Module and scripts to talk to DNSimple API',
	EXE_FILES	=> [qw|scripts/dnsimple-ds|],
);
