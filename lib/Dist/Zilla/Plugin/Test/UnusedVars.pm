use strict;
use warnings;

package Dist::Zilla::Plugin::Test::UnusedVars;
# ABSTRACT: Release tests for unused variables

our $VERSION = '2.001002';

use Path::Tiny;
use Moose;
use Sub::Exporter::ForMethods 'method_installer';
use Data::Section 0.004 { installer => method_installer }, '-setup';
use namespace::autoclean;

with qw(
    Dist::Zilla::Role::FileGatherer
    Dist::Zilla::Role::TextTemplate
    Dist::Zilla::Role::PrereqSource
);

has files => (
    is  => 'ro',
    isa => 'Maybe[ArrayRef[Str]]',
    predicate => 'has_files',
);

has test_filename => (
    is      => 'ro',
    isa     => 'Str',
    default => 'xt/release/unused-vars.t',
);

sub mvp_multivalue_args { return qw/ files / }
sub mvp_aliases { return { file => 'files', filename => 'test_filename' } }

sub gather_files {
    my $self = shift;
    my $file = $self->test_filename;

    require Dist::Zilla::File::InMemory;
    $self->add_file(
        Dist::Zilla::File::InMemory->new({
            name    => $file,
            content => $self->fill_in_string(
                ${ $self->section_data('__TEST__') },
                {
                    has_files => $self->has_files,
                    files => ($self->has_files
                        ? [ map path($_)->relative('lib')->stringify, @{ $self->files } ]
                        : []
                    ),
                }
            ),
        })
    );
};

sub register_prereqs {
    my $self = shift;

    $self->zilla->register_prereqs(
        {
            phase => 'develop',
            type  => 'requires',
        },
        'Test::Vars' => 0,
    );
}

__PACKAGE__->meta->make_immutable;
1;

=pod

=for Pod::Coverage mvp_multivalue_args mvp_aliases gather_files register_prereqs

=head1 SYNOPSIS

In your F<dist.ini>:

    [Test::UnusedVars]

Or, give a list of files to test:

    [Test::UnusedVars]
    filename = xt/release/unused-vars.t
    file = lib/My/Module.pm
    file = bin/verify-this

=head1 DESCRIPTION

This is an extension of L<Dist::Zilla::Plugin::InlineFiles>, providing the
following file:

    xt/release/unused-vars.t - a standard Test::Vars test

=cut

__DATA__
___[ __TEST__ ]___
use Test::More 0.96 tests => 1;
use Test::Vars;

subtest 'unused vars' => sub {
{{
$has_files
    ? 'my @files = (' . "\n"
        . join(",\n", map q{    '}.$_.q{'}, map { s{'}{\\'}g; $_ } @files)
        . "\n" . ');' . "\n"
        . 'vars_ok($_) for @files;'
    : 'all_vars_ok();'
}}
};
