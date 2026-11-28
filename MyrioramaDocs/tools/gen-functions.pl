#!/usr/bin/perl
# Myriorama
# Copyright © 2026 Maciej Bartosiak
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Generates md/en/05-functions.md from the program's code:
#   - function names:        FormulaParser.swift (enum BuiltinFunction)
#   - categories, arguments: FunctionLibrary.swift (switches `category`, `parameters`)
#   - category titles:       Myriorama/Localizable.xcstrings (functions.group.*)
#   - descriptions:          Myriorama/Resources/Functions.xcstrings
# The hand-written introduction comes from src/05-functions-intro.md.
# Usage (from the project root or anywhere):
#   perl MyrioramaDocs/tools/gen-functions.pl
use strict;
use warnings;
use utf8;
use File::Basename qw(dirname);
use File::Spec;
use JSON::PP;

binmode STDOUT, ':encoding(UTF-8)';

my $docs = File::Spec->rel2abs(File::Spec->catdir(dirname(__FILE__), '..'));
my $root = File::Spec->catdir($docs, '..');
my $core = "$root/MyrioramaCore/Sources/MyrioramaCore";

sub slurp {
	my ($path) = @_;
	open my $fh, '<:encoding(UTF-8)', $path or die "$path: $!\n";
	local $/;
	my $text = <$fh>;
	close $fh;
	return $text;
}

# Swift case name -> function name, in declaration order.
my $parser = slurp("$core/FormulaParser.swift");
$parser =~ /enum BuiltinFunction\b[^{]*\{(.*?)\n\t\/\/\//s or die "BuiltinFunction not found\n";
my $enum = $1;
my %name_of;
while ($enum =~ /`?(\w+)`?\s*=\s*"([A-Z0-9]+)"/g) {
	$name_of{$1} = $2;
}
die "no functions found\n" unless %name_of;

# Body of `var <property>: ... { switch self { ... } }` in FunctionLibrary.swift.
my $library = slurp("$core/FunctionLibrary.swift");

sub switch_body {
	my ($property) = @_;
	$library =~ /var $property:[^{]*\{\s*switch self \{(.*?)\n\t\t\}\n\t\}/s or die "switch of $property not found\n";
	return $1;
}

# Splits a switch body into [case names, expression] pairs.
sub cases {
	my ($body) = @_;
	my @result;
	for my $chunk (split /\n\t\tcase /, "\n$body") {
		next unless $chunk =~ /\S/;
		$chunk =~ s/^\s+//;
		my ($names, $expression) = $chunk =~ /^(.*?):\s*\n(.*)$/s or die "cannot read case: $chunk\n";
		$expression =~ s/^\s*\/\/[^\n]*\n//mg;
		$expression =~ s/^\s+|\s+$//g;
		my @names = map { s/^\.//r =~ s/`//gr } grep { /\S/ } split /[\s,]+/, $names;
		push @result, [\@names, $expression];
	}
	return @result;
}

my %category_of;
for my $case (cases(switch_body('category'))) {
	my ($names, $expression) = @$case;
	(my $category = $expression) =~ s/^\.//;
	$category_of{$_} = $category for @$names;
}

# The signature as FunctionInfo.signature shows it: optional arguments in
# brackets, a repeating argument followed by ", …" (except `list`, which
# stands for any number of values by itself), values without parentheses
# as the name alone.
sub parameters {
	my ($expression) = @_;
	return undef if $expression eq 'nil';
	my @parameters;
	while ($expression =~ /(plain|argument|optional|list|range|FunctionParameter)\(([^()]*)\)/g) {
		my ($helper, $arguments) = ($1, $2);
		my @strings = $arguments =~ /"([^"]*)"/g;
		if ($helper eq 'plain') {
			push @parameters, @strings;
		} elsif ($helper eq 'argument') {
			push @parameters, $strings[0];
		} elsif ($helper eq 'optional') {
			push @parameters, "[$strings[0]]";
		} elsif ($helper eq 'list') {
			push @parameters, $strings[0] // 'list';
		} elsif ($helper eq 'range') {
			push @parameters, $strings[0] // 'range';
		} else {
			# The name is a literal or FunctionParameter.listPlaceholder.
			my $name = $strings[0] // ($arguments =~ /listPlaceholder/ ? 'list' : die "no name in FunctionParameter($arguments)\n");
			my $text = $arguments =~ /optional:\s*true/ ? "[$name]" : $name;
			$text .= ', …' if $arguments =~ /repeats:\s*true/ && $name ne 'list';
			push @parameters, $text;
		}
	}
	return \@parameters;
}

my %signature_of;
for my $case (cases(switch_body('parameters'))) {
	my ($names, $expression) = @$case;
	my $parameters = parameters($expression);
	for my $case_name (@$names) {
		my $name = $name_of{$case_name} // die "unknown function case .$case_name\n";
		$signature_of{$name} = defined $parameters ? "$name(" . join(', ', @$parameters) . ')' : $name;
	}
}

my $catalog = decode_json(do { local $/; open my $fh, '<:raw', "$root/Myriorama/Localizable.xcstrings" or die $!; <$fh> });
my $descriptions = decode_json(do { local $/; open my $fh, '<:raw', "$root/Myriorama/Resources/Functions.xcstrings" or die $!; <$fh> });

sub localized {
	my ($table, $key) = @_;
	my $entry = $table->{strings}{$key} or die "missing string $key\n";
	return $entry->{localizations}{en}{stringUnit}{value} // die "no English value for $key\n";
}

# Categories in the order of FunctionCategory, as the Functions Reference lists them.
$library =~ /enum FunctionCategory\b[^{]*\{(.*?)\n\}/s or die "FunctionCategory not found\n";
my @categories = $1 =~ /case (\w+)/g;

my @functions = sort values %name_of;
for my $name (@functions) {
	my ($case_name) = grep { $name_of{$_} eq $name } keys %name_of;
	die "no category for $name\n" unless $category_of{$case_name};
	die "no signature for $name\n" unless $signature_of{$name};
}

my $intro = slurp("$docs/src/05-functions-intro.md");
$intro =~ s/\s+$//;
my $out = "$intro\n";
for my $category (@categories) {
	my $title = localized($catalog, "functions.group.$category");
	my @members = grep {
		my $function = $_;
		my ($case_name) = grep { $name_of{$_} eq $function } keys %name_of;
		$category_of{$case_name} eq $category;
	} @functions;
	$out .= "\n## $title functions {#" . lc($title) . "-functions}\n";
	for my $name (@members) {
		$out .= "\n### $name {#fn-" . lc($name) . "}\n\n`$signature_of{$name}`\n";
		for my $paragraph (split /\n\n+/, localized($descriptions, $name)) {
			$paragraph =~ s/\n/ /g;
			$out .= "\n$paragraph\n";
		}
	}
}

my $target = "$docs/md/en/05-functions.md";
open my $fh, '>:encoding(UTF-8)', $target or die "$target: $!\n";
print {$fh} $out;
close $fh;
printf "%s: %d functions in %d categories\n", $target, scalar @functions, scalar @categories;
