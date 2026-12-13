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
 if ($method==='POST' && in_array($path,['/register','/login'],true)) {
  $email = strtolower(trim((string)($body['email']??'')));
  $password = (string)($body['password']??'');
  if (!filter_var($email,FILTER_VALIDATE_EMAIL) || strlen($email)>254 || strlen($password)>72) respond(422,['error'=>'Invalid credentials']);
  if ($path==='/register') {
   $name=trim((string)($body['name']??''));
   if (strlen($password)<12 || !$name || strlen($name)>100) respond(422,['error'=>'Name and password of at least 12 characters required']);
   try {
    $db->prepare('INSERT INTO users(email,name,password_hash) VALUES(?,?,?)')->execute([$email,$name,password_hash($password,PASSWORD_DEFAULT)]);
   } catch (PDOException $e) { if ($e->getCode()==='23000') respond(409,['error'=>'Account unavailable']); throw $e; }
  }
  $q=$db->prepare('SELECT id,password_hash FROM users WHERE email=?'); $q->execute([$email]); $user=$q->fetch(PDO::FETCH_ASSOC);
  if (!$user || !password_verify($password,$user['password_hash'])) respond(401,['error'=>'Invalid credentials']);
  $token=bin2hex(random_bytes(32));
  $db->prepare('INSERT INTO sessions VALUES(?,?,DATE_ADD(UTC_TIMESTAMP(), INTERVAL 30 DAY))')->execute([hash('sha256',$token),$user['id']]);
  respond(200,['token'=>$token]);
 }
 $auth=$_SERVER['HTTP_AUTHORIZATION']??'';
 if (!preg_match('/^Bearer ([a-f0-9]{64})$/D',$auth,$m)) respond(401,['error'=>'Unauthorized']);
 $hash=hash('sha256',$m[1]);
 $q=$db->prepare('SELECT user_id FROM sessions WHERE token_hash=? AND expires_at>UTC_TIMESTAMP()'); $q->execute([$hash]); $id=$q->fetchColumn();
 if (!$id) respond(401,['error'=>'Unauthorized']);
 if ($path==='/logout' && $method==='POST') {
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
