<?php
declare(strict_types=1);
header('Content-Type: application/json');
header('Cache-Control: no-store');
function respond(int $status, array $data): never {
 http_response_code($status); echo json_encode($data); exit;
}
try {
 $db = new PDO(getenv('DB_DSN'), getenv('DB_USER'), getenv('DB_PASSWORD'), [PDO::ATTR_ERRMODE=>PDO::ERRMODE_EXCEPTION, PDO::ATTR_EMULATE_PREPARES=>false]);
 $path = parse_url($_SERVER['REQUEST_URI'], PHP_URL_PATH);
 $method = $_SERVER['REQUEST_METHOD'];
 if ($method === 'POST') {
  $raw = file_get_contents('php://input', false, null, 0, 65537);
  if (strlen($raw)>65536) respond(413,['error'=>'Request too large']);
  $body = json_decode($raw,true);
  if (!is_array($body)) respond(400,['error'=>'Invalid JSON']);
 }
 if ($method==='POST' && $path==='/auth/google') {
  $token=$body['id_token']??null;
  $aud=getenv('GOOGLE_WEB_CLIENT_ID');
  if (!is_string($token) || strlen($token)>8192 || !$aud) respond(400,['error'=>'Invalid authentication configuration or token']);
  // Google API client validates signature, issuer, audience and expiry.
  require dirname(__DIR__).'/vendor/autoload.php';
  $client=new Google\Client(['client_id'=>$aud]);
  $claims=$client->verifyIdToken($token);
  if (!$claims || !in_array($claims['iss']??'', ['accounts.google.com','https://accounts.google.com'],true) || empty($claims['sub']) || !in_array($claims['email_verified']??false,[true,'true'],true) || empty($claims['email'])) respond(401,['error'=>'Invalid Google identity']);
  $db->prepare('INSERT INTO users(google_sub,email,name) VALUES(?,?,?) ON DUPLICATE KEY UPDATE name=IF(google_sub=VALUES(google_sub),VALUES(name),name)')->execute([$claims['sub'],$claims['email'],substr($claims['name']??'Google user',0,100)]);
  $q=$db->prepare('SELECT id FROM users WHERE google_sub=?'); $q->execute([$claims['sub']]); $id=$q->fetchColumn();
  if (!$id) respond(409,['error'=>'Account conflict']);
  $session=bin2hex(random_bytes(32));
  $db->prepare('INSERT INTO sessions VALUES(?,?,DATE_ADD(UTC_TIMESTAMP(), INTERVAL 30 DAY))')->execute([hash('sha256',$session),$id]);
  respond(200,['token'=>$session]);
 }
 $auth=$_SERVER['HTTP_AUTHORIZATION']??'';
 if (!preg_match('/^Bearer ([a-f0-9]{64})$/D',$auth,$m)) respond(401,['error'=>'Unauthorized']);
 $hash=hash('sha256',$m[1]);
 $q=$db->prepare('SELECT user_id FROM sessions WHERE token_hash=? AND expires_at>UTC_TIMESTAMP()'); $q->execute([$hash]); $id=$q->fetchColumn();
 if (!$id) respond(401,['error'=>'Unauthorized']);
 if ($path==='/devices/register' && $method==='POST') {
  $device=$body['token']??null;
  if (!is_string($device) || !preg_match('/^[a-f0-9]{32,256}$/D',$device)) respond(422,['error'=>'Invalid device']);
  $db->prepare('INSERT INTO devices(token,user_id) VALUES(?,?) ON DUPLICATE KEY UPDATE user_id=VALUES(user_id)')->execute([$device,$id]);
  respond(200,['ok'=>true]);
 }
 if ($path==='/logout' && $method==='POST') {
  $db->prepare('DELETE FROM devices WHERE user_id=?')->execute([$id]);
  $db->prepare('DELETE FROM sessions WHERE token_hash=?')->execute([$hash]); respond(200,['ok'=>true]);
 }
 if ($path==='/me' && $method==='GET') {
  $q=$db->prepare('SELECT id,name,email FROM users WHERE id=?'); $q->execute([$id]); respond(200,['user'=>$q->fetch(PDO::FETCH_ASSOC)]);
 }
 if ($path==='/friends' && $method==='GET') {
  $q=$db->prepare('SELECT u.id,u.name,f.accepted,f.requester FROM friendships f JOIN users u ON u.id=IF(f.requester=?,f.recipient,f.requester) WHERE f.requester=? OR f.recipient=?'); $q->execute([$id,$id,$id]); respond(200,['friends'=>$q->fetchAll(PDO::FETCH_ASSOC)]);
 }
 if ($path==='/friends/request' && $method==='POST') {
  $target=filter_var($body['user_id']??null,FILTER_VALIDATE_INT);
  if (!$target || $target==(int)$id) respond(422,['error'=>'Invalid recipient']);
  $q=$db->prepare('SELECT id FROM users WHERE id=?'); $q->execute([$target]); if (!$q->fetchColumn()) respond(404,['error'=>'User not found']);
  $db->prepare('INSERT IGNORE INTO friendships(requester,recipient) VALUES(?,?)')->execute([$id,$target]); respond(200,['ok'=>true]);
 }
 if ($path==='/friends/accept' && $method==='POST') {
  $db->prepare('UPDATE friendships SET accepted=TRUE WHERE requester=? AND recipient=?')->execute([(int)($body['user_id']??0),$id]); respond(200,['ok'=>true]);
 }
 respond(404,['error'=>'Not found']);
} catch(Throwable $e) { error_log($e->getMessage()); respond(500,['error'=>'Server error']); }
