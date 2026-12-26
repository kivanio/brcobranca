# frozen_string_literal: true

module Brcobranca
  module Boleto
    # Cresol (Confederacao de Cooperativas Centrais Unicred/Cresol)
    class Cresol < Base
      validates_length_of :agencia, maximum: 4
      validates_length_of :conta_corrente, maximum: 7
      validates_length_of :nosso_numero, maximum: 11
      validates_length_of :carteira, maximum: 2

      def initialize(campos = {})
        padrao = {
          carteira: "09",
          local_pagamento: "Pagar preferencialmente na Rede Cresol"
        }
        campos = padrao.merge!(campos)
        super(campos)
      end

      # Codigo do banco emissor (3 digitos sempre)
      #
      # @return [String] 3 caracteres numericos.
      def banco
        "133"
      end

      # Codigo da cooperativa (ocupa o lugar da agencia).
      #
      # @return [String] 4 caracteres numericos.
      def agencia=(valor)
        @agencia = valor.to_s.rjust(4, "0") if valor
      end

      # Numero da carteira de cobranca.
      #
      # @return [String] 2 caracteres numericos.
      def carteira=(valor)
        @carteira = valor.to_s.rjust(2, "0") if valor
      end

      # Conta corrente do cooperado.
      #
      # @return [String] 7 caracteres numericos.
      def conta_corrente=(valor)
        @conta_corrente = valor.to_s.rjust(7, "0") if valor
      end

      # Nosso numero utilizado para identificar o boleto.
      #
      # @return [String] 11 caracteres numericos.
      def nosso_numero=(valor)
        @nosso_numero = valor.to_s.rjust(11, "0") if valor
      end

      # Fator de vencimento calculado com base em uma data-base propria da
      # Cresol (29/05/2022), diferente da data-base padrao FEBRABAN
      # (07/10/1997). Assim como no padrao FEBRABAN, ao ultrapassar 9999 o
      # fator volta para 1000, reiniciando um ciclo de 9.000 dias (de 1000
      # a 9999) a cada vez que isso ocorre.
      #
      # @return [String] 4 caracteres numericos.
      def fator_vencimento
        data_base = Date.parse("2022-05-29")
        dias = Integer(data_vencimento - data_base)
        return dias.to_s if dias <= 9999

        (1000 + ((dias - 1000) % 9000)).to_s
      end

      # Digito verificador do nosso numero.
      #
      # Calculado pelo modulo 11, com pesos de 2 a 7 (ciclicos, da direita
      # para a esquerda), sobre a concatenacao CARTEIRA (2 digitos) + NOSSO
      # NUMERO (11 digitos). Caso o resto da divisao seja 0, o DV e 0; caso
      # seja 1, o DV e a letra "P"; nos demais casos, o DV e 11 menos o
      # resto.
      #
      # @return [String] 1 caractere.
      def nosso_numero_dv
        "#{carteira}#{nosso_numero}".modulo11(
          multiplicador: [2, 3, 4, 5, 6, 7]
        ) do |total|
          resto = total % 11
          if resto.zero?
            "0"
          elsif resto == 1
            "P"
          else
            (11 - resto).to_s
          end
        end
      end

      # Nosso numero para exibicao no boleto.
      #
      # @return [String]
      # @example
      #  boleto.nosso_numero_boleto #=> "09/00000000003-8"
      def nosso_numero_boleto
        "#{carteira}/#{nosso_numero}-#{nosso_numero_dv}"
      end

      # Digito verificador do codigo da cooperativa (campo agencia).
      #
      # O manual oficial da Cresol nao documenta uma regra propria para
      # este digito (ele e meramente informativo no boleto, nao entra no
      # codigo de barras nem na linha digitavel); por isso, seguimos aqui
      # a mesma convencao do modulo 11 usada para o Nosso Numero (restos
      # 10 e 11 mapeados para 0), para nunca exibir dois digitos.
      #
      # @return [String] 1 caractere numerico.
      def agencia_dv
        agencia.modulo11(mapeamento: { 10 => 0, 11 => 0 })
      end

      # Digito verificador da conta corrente do cooperado.
      #
      # Mesma ressalva de {#agencia_dv}: regra nao documentada no manual
      # oficial, usamos a convencao do modulo 11 com restos 10 e 11
      # mapeados para 0.
      #
      # @return [String] 1 caractere numerico.
      def conta_corrente_dv
        conta_corrente.modulo11(mapeamento: { 10 => 0, 11 => 0 })
      end

      # Codigo da cooperativa + conta corrente do cooperado para exibicao
      # no boleto.
      #
      # @return [String]
      # @example
      #  boleto.agencia_conta_boleto #=> "1026-0 / 0003892-0"
      def agencia_conta_boleto
        "#{agencia}-#{agencia_dv} / #{conta_corrente}-#{conta_corrente_dv}"
      end

      # Segunda parte do codigo de barras (campo livre, 25 posicoes).
      #
      # 20 a 23 | 04 | Codigo da cooperativa<br/>
      # 24 a 25 | 02 | Carteira<br/>
      # 26 a 36 | 11 | Nosso Numero (sem DV)<br/>
      # 37 a 43 | 07 | Conta corrente (sem DV)<br/>
      # 44 a 44 | 01 | Zero fixo<br/>
      #
      # @return [String] 25 caracteres numericos.
      def codigo_barras_segunda_parte
        "#{agencia}#{carteira}#{nosso_numero}#{conta_corrente}0"
      end
    end
  end
end
