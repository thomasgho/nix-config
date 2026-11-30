{
  pkgs,
  env,
  smallerEnv,
}:
pkgs.runCommand "shell-check"
  {
    nativeBuildInputs = with pkgs; [
      bashInteractive
      util-linux
      gnugrep
      coreutils
    ];
  }
  ''
    bash ${./run} ${env} ${smallerEnv}
    touch $out
  ''
