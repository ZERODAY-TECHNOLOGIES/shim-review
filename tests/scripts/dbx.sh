. /w/scripts/lib.sh
cd $V/sbat; openssl x509 -in $K/zeroday-db.crt -outform DER -out zd.der
sbsiglist --owner $OWNER --type x509 --output zd.esl zd.der
sbvarsign --key $K/kek.key --cert $K/kek.crt --guid d719b2cb-3d3a-4596-a3bc-dad00e67656f --output dbx-zd dbx zd.esl; ls -la dbx-zd
virt-fw-vars -i $FW/OVMF_VARS_4M.fd -o /tmp/v.fd --set-pk $OWNER $K/pk.crt --add-kek $OWNER $K/kek.crt --add-db $OWNER $K/vendor-ca.crt --set-dbx dbx-zd --sb && virt-fw-vars -i /tmp/v.fd -p | grep -A2 -i dbx
