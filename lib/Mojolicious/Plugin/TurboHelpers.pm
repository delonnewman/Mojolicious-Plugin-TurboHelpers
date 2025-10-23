package Mojolicious::Plugin::TurboHelpers;
use Mojo::Base 'Mojolicious::Plugin';

use subs qw(extract_block);

# Plugin registration

sub register {
  my $self = shift;
  my $app  = shift;

  # Frame Requests
  $app->helper(turbo_frame_request_id => \&turbo_frame_request_id);
  $app->helper(is_turbo_frame_request => \&is_turbo_frame_request);

  # Frame Tag Helper
  $app->helper(turbo_frame_tag => \&turbo_frame_tag);

  # Hotwire Native
  $app->helper(is_hotwire_native_app          => \&is_hotwire_native_app);
  $app->helper(recede_or_redirect_to          => \&recede_or_redirect_to);
  $app->helper(resume_or_redirect_to          => \&resume_or_redirect_to);
  $app->helper(refresh_or_redirect_to         => \&refresh_or_redirect_to);
  $app->helper(recede_or_redirect_back_or_to  => \&recede_or_redirect_back_or_to);
  $app->helper(resume_or_redirect_back_or_to  => \&resume_or_redirect_back_or_to);
  $app->helper(refresh_or_redirect_back_or_to => \&refresh_or_redirect_back_or_to);
}

# Helper functions

# See https://github.com/hotwired/turbo-rails/blob/cb47713ab2abc0692e36215cb7e60d48461ae654/app/controllers/turbo/frames/frame_request.rb
# TODO: Add layout support, etags?

sub turbo_frame_request_id {
  my $c = shift;
  return $c->req->headers->header('Turbo-Frame');
}

sub is_turbo_frame_request {
  my $c = shift;
  return defined turbo_frame_request_id($c);
}

sub turbo_frame_tag {
  my $c     = shift;
  my $block = extract_block \@_;    # last arg may be a block
  my $id    = shift if @_ % 2;      # first arg may be an id

  # collect attributes
  my %attrs = @_;
  $attrs{id}  = $id                      if $id;
  $attrs{src} = $c->url_for($attrs{src}) if $attrs{src} && ref $attrs{src} ne 'Mojo::URL';

  return $c->tag('turbo-frame', %attrs, $block);
}


# Hotwire Native applications are identified by having the string "Hotwire Native" as part of their user agent.
# Legacy Turbo Native applications use the "Turbo Native" string.
sub is_hotwire_native_app {
  my $c  = shift;
  my $ua = $c->req->headers->header('User-Agent');
  return unless $ua;
  $c->app->log->info("User-Agent: $ua");

  my $determination = $ua =~ /(Turbo|Hotwire) Native/;
  $c->app->log->info('Is Hotwire Native?', $determination ? 'Yes' : 'No');

  return $determination;
}

# Tell the Turbo Native app to dismiss a modal (if presented) or pop a screen off of the navigation stack.
# Otherwise redirect to the given URL if Turbo Native is not present.
sub recede_or_redirect_to {
  my ($c, $url, %options) = @_;
  _turbo_native_action_or_redirect($c, $url, 'recede', 'to', %options);
}

# Tell the Turbo Native app to ignore this navigation, otherwise redirect to the given URL if Turbo Native is not present.
sub resume_or_redirect_to {
  my ($c, $url, %options) = @_;
  _turbo_native_action_or_redirect($c, $url, 'resume', 'to', %options);
}

# Tell the Turbo Native app to refresh the current screen, otherwise redirect to the given URL if Turbo Native is not present.
sub refresh_or_redirect_to {
  my ($c, $url, %options) = @_;
  _turbo_native_action_or_redirect($c, $url, 'refresh', 'to', %options);
}

# Same as L<recede_or_redirect_to> but redirects to the previous page or provided fallback location if the Turbo Native app is not present.
sub recede_or_redirect_back_or_to {
  my ($c, $url, %options) = @_;
  _turbo_native_action_or_redirect($c, $url, 'recede', 'back', %options);
}

# Same as L<resume_or_redirect_to> but redirects to the previous page or provided fallback location if the Turbo Native app is not present.
sub resume_or_redirect_back_or_to {
  my ($c, $url, %options) = @_;
  _turbo_native_action_or_redirect($c, $url, 'resume', 'back', %options);
}

# Tell the Turbo Native app to refresh the current screen, otherwise redirect to the given URL if Turbo Native is not present.
sub refresh_or_redirect_back_or_to {
  my ($c, $url, %options) = @_;
  _turbo_native_action_or_redirect($c, $url, 'refresh', 'back', %options);
}

# Private

# A partial port of https://github.com/hotwired/turbo-rails/blob/cb47713ab2abc0692e36215cb7e60d48461ae654/app/controllers/turbo/native/navigation.rb#L54
sub _turbo_native_action_or_redirect {
  my ($c, $url, $action, $redirect_type, %options) = @_;
  my $native_params = $options{native_params} || {};

  if (is_hotwire_native_app($c)) {
    $c->redirect_to("turbo_${action}_historical_location", %$native_params);    # add notice?
  }
  elsif ($redirect_type eq 'back') {
    _redirect_back($c, $url, %options);
  }
  else {
    $c->redirect_to($url, %options);
  }
}

sub _redirect_back {
  my ($c, $fallback_location, %options) = @_;
  my $referrer = $c->req->headers->referrer;

  if ($referrer) {
    $c->redirect_to($referrer, %options);
  }
  else {
    $c->redirect_to($fallback_location, %options);
  }
}

# Utils

sub extract_block {
  my $arrayref = shift;
  return delete $arrayref->[-1] if ref $arrayref->[-1] eq 'CODE';
  return undef;
}

1;
