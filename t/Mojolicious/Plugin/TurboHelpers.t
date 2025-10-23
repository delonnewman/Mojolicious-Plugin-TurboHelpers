package Mojolicious::Plugin::TurboHelpers::Test;
use Mojo::Base -signatures;

use Mojo::File qw(curfile);
use Mojolicious;

use Test::Mojo;
use Test::More;

my $app = Mojolicious->new(home => curfile->sibling('..', '..', '..'));
$app->plugin('TurboHelpers');

# Add named route
$app->routes->get('/hey')->to(cb => sub { shift->render(text => 'hey') })->name('named');

my $hotwire_user_agent
  = 'Mozilla/5.0 (iPhone; CPU iPhone OS 18_2 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Hotwire Native iOS; Turbo Native iOS; bridge-components: []';

my $safari_user_agent
  = 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.3.1 Safari/605.1.15';

# is_hotwire_native_app
subtest 'is_hotwire_native_app returns truthy if the user agent is a hotwire native app' => sub {
  my $ctx = $app->build_controller;

  $ctx->req->headers->header('User-Agent' => $hotwire_user_agent);
  ok $ctx->is_hotwire_native_app;
};

subtest 'is_hotwire_native_app returns falsy if the user agent is not a hotwire native app' => sub {
  my $ctx = $app->build_controller;

  $ctx->req->headers->header('User-Agent' => $safari_user_agent);
  ok !$ctx->is_hotwire_native_app;
};

# turbo_frame_request_id
subtest 'turbo_frame_request_id returns the id in the x-turbo-request-id header if present' => sub {
  my $id  = '1153f7fc-ecc5-4b31-a4e6-c5b3b6f9a6bd';
  my $ctx = $app->build_controller;

  $ctx->req->headers->header('Turbo-Frame' => $id);
  is $ctx->turbo_frame_request_id => $id;
};

subtest 'turbo_frame_request_id returns undef if the header is not present' => sub {
  my $ctx = $app->build_controller;

  is $ctx->turbo_frame_request_id => undef;
};

# is_turbo_frame_request
subtest 'is_turbo_driven returns truthy if the request is from turbo drive' => sub {
  my $ctx = $app->build_controller;

  $ctx->req->headers->header('Turbo-Frame' => '1153f7fc-ecc5-4b31-a4e6-c5b3b6f9a6bd');
  ok $ctx->is_turbo_frame_request;
};

subtest 'is_turbo_frame_request returns falsy if the request is not from turbo drive' => sub {
  my $ctx = $app->build_controller;

  ok !$ctx->is_turbo_frame_request;
};

# turbo_frame_tag

subtest 'turbo_frame_tag renders a turbo-frame tag with and id if one is given' => sub {
  my $ctx  = $app->build_controller;
  my $html = $ctx->turbo_frame_tag('my_id');

  like $html, qr/id="my_id"/, 'html has an id';
};

subtest 'turbo_frame_tag renders a turbo-frame tag with whatever attributes are given' => sub {
  my $ctx  = $app->build_controller;
  my $html = $ctx->turbo_frame_tag(id => 'my_id', target => "#home");

  like $html, qr/id="my_id"/,     'html has an id';
  like $html, qr/target="#home"/, 'html has a target attribute';
};

subtest 'turbo_frame_tag renders an empty turbo-frame tag when no attributes are given' => sub {
  my $ctx  = $app->build_controller;
  my $html = $ctx->turbo_frame_tag;

  like $html, qr{<turbo-frame></turbo-frame>}, 'html does not have an id';
};

subtest 'turbo_frame_tag renders src with url_for if a string is given' => sub {
  my $ctx  = $app->build_controller;
  my $html = $ctx->turbo_frame_tag(src => 'named');

  like $html, qr{src="/hey"}, 'html has a src attribute';
};

subtest 'turbo_frame_tag renders src as a URL when a Mojo::URL object is given' => sub {
  my $ctx  = $app->build_controller;
  my $html = $ctx->turbo_frame_tag(src => $ctx->url_for('named')->query(q => 'you'));

  like $html, qr{src="/hey\?q=you"}, 'html has a src attribute';
};

subtest 'turbo_frame_tag renders the return value of a block as a body' => sub {
  my $ctx  = $app->build_controller;
  my $html = $ctx->turbo_frame_tag(id => 'this-is', sub {'Cool'});

  like $html, qr{<turbo-frame id="this-is">Cool</turbo-frame>}, 'html has body from code ref';
};

done_testing;
