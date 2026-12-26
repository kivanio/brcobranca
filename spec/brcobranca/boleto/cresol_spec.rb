# frozen_string_literal: true

require "spec_helper"

RSpec.describe Brcobranca::Boleto::Cresol do # :nodoc:[all]
  let(:valid_attributes) do
    {
      data_documento: Date.parse("2021-05-14"),
      data_vencimento: Date.parse("2021-06-14"),
      aceite: "N",
      valor: 5.0,
      cedente: "Kivanio Barbosa",
      documento_cedente: "12345678912",
      sacado: "Claudio Pozzebom",
      sacado_documento: "12345678900",
      agencia: "1026",
      conta_corrente: "3892",
      carteira: "09",
      nosso_numero: "3"
    }
  end

  it "Criar nova instancia com atributos padroes" do
    boleto_novo = described_class.new

    expect(boleto_novo.banco).to eql("133")
    expect(boleto_novo.especie_documento).to eql("DM")
    expect(boleto_novo.especie).to eql("R$")
    expect(boleto_novo.moeda).to eql("9")
    expect(boleto_novo.aceite).to eql("S")
    expect(boleto_novo.valor_documento).to eq(0.0)
    expect(boleto_novo.local_pagamento).to(
      eql("Pagar preferencialmente na Rede Cresol")
    )
    expect(boleto_novo.carteira).to eql("09")
  end

  it "Criar nova instancia com atributos validos" do
    boleto_novo = described_class.new(valid_attributes)

    expect(boleto_novo.banco).to eql("133")
    expect(boleto_novo.data_vencimento).to eql(Date.parse("2021-06-14"))
    expect(boleto_novo.aceite).to eql("N")
    expect(boleto_novo.valor_documento).to eq(5.0)
    expect(boleto_novo.cedente).to eql("Kivanio Barbosa")
    expect(boleto_novo.sacado).to eql("Claudio Pozzebom")
    expect(boleto_novo.agencia).to eql("1026")
    expect(boleto_novo.conta_corrente).to eql("0003892")
    expect(boleto_novo.carteira).to eql("09")
    expect(boleto_novo.nosso_numero).to eql("00000000003")
  end

  it "Nao permitir gerar boleto com atributos invalidos" do
    boleto_novo = described_class.new
    expect { boleto_novo.codigo_barras }.to(
      raise_error(Brcobranca::BoletoInvalido)
    )
  end

  it "Montar nosso_numero_boleto" do
    boleto_novo = described_class.new(valid_attributes)

    expect(boleto_novo.nosso_numero_boleto).to eql("09/00000000003-8")
  end

  it "Montar agencia_conta_boleto" do
    boleto_novo = described_class.new(valid_attributes)

    expect(boleto_novo.agencia_dv).to be(0)
    expect(boleto_novo.conta_corrente_dv).to be(0)
    expect(boleto_novo.agencia_conta_boleto).to eql("1026-0 / 0003892-0")
  end

  # Exemplos do manual "Especificacoes Tecnicas Cobranca Bancaria Banco 133"
  # (carteira 09) e de um titulo real de homologacao.
  it "Montar digito verificador do nosso numero (carteira 19)" do
    { "1" => "P", "2" => "8", "6" => "0" }.each do |nosso_numero, dv|
      atributos = valid_attributes.merge(
        carteira: "19", nosso_numero: nosso_numero
      )
      boleto_novo = described_class.new(atributos)
      expect(boleto_novo.nosso_numero_dv).to eql(dv)
    end
  end

  it "Montar digito verificador do nosso numero (carteira 09)" do
    { "3" => "8", "6362" => "5", "5" => "4" }.each do |nosso_numero, dv|
      atributos = valid_attributes.merge(
        carteira: "09", nosso_numero: nosso_numero
      )
      boleto_novo = described_class.new(atributos)
      expect(boleto_novo.nosso_numero_dv).to eql(dv)
    end
  end

  it "Montar codigo de barras" do
    boleto_novo = described_class.new(valid_attributes)

    expect(boleto_novo.codigo_barras_segunda_parte).to(
      eql("1026090000000000300038920")
    )
    expect(boleto_novo.codigo_barras_segunda_parte.size).to be(25)
  end

  it "Calcular fator de vencimento com a data-base propria da Cresol" do
    atributos1 = valid_attributes.merge(
      data_vencimento: Date.parse("2025-02-22")
    )
    boleto_novo = described_class.new(atributos1)
    expect(boleto_novo.fator_vencimento).to eql("1000")

    atributos2 = valid_attributes.merge(
      data_vencimento: Date.parse("2025-02-24")
    )
    boleto_novo = described_class.new(atributos2)
    expect(boleto_novo.fator_vencimento).to eql("1002")

    atributos3 = valid_attributes.merge(
      data_vencimento: Date.parse("2026-12-21")
    )
    boleto_novo = described_class.new(atributos3)
    expect(boleto_novo.fator_vencimento).to eql("1667")
  end

  it "Reiniciar o fator de vencimento a cada ciclo de 9.000 dias" do
    data_base = Date.parse("2022-05-29")

    boleto_novo = described_class.new(
      valid_attributes.merge(data_vencimento: data_base + 9999)
    )
    expect(boleto_novo.fator_vencimento).to eql("9999")

    boleto_novo = described_class.new(
      valid_attributes.merge(data_vencimento: data_base + 10_000)
    )
    expect(boleto_novo.fator_vencimento).to eql("1000")

    boleto_novo = described_class.new(
      valid_attributes.merge(data_vencimento: data_base + 18_999)
    )
    expect(boleto_novo.fator_vencimento).to eql("9999")

    boleto_novo = described_class.new(
      valid_attributes.merge(data_vencimento: data_base + 19_000)
    )
    expect(boleto_novo.fator_vencimento).to eql("1000")
  end
end
