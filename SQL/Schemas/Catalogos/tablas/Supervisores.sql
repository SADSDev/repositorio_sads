USE [DataMart]
GO

/****** Objeto: Table [PWST].[CATALOGOS_Supervisores] Fecha de script: 02/12/2026 03:34:13 p. m. ******/
SET ANSI_NULLS ON
GO

SET QUOTED_IDENTIFIER ON
GO

CREATE TABLE [PWST].[CATALOGOS_Supervisores](
	[Codigo] [varchar](20) NOT NULL,
	[NUR] [varchar](20) NOT NULL,
	[Grupo] [varchar](50) NOT NULL,
	[Agencia] [int] NOT NULL,
	[FechaAlta] [datetime] NOT NULL,
	[FechaModificacion] [datetime] NULL,
	[Activo] [bit] NOT NULL
) ON [PRIMARY]
GO

ALTER TABLE [PWST].[CATALOGOS_Supervisores]  WITH CHECK ADD  CONSTRAINT [FK_CATALOGOS_Supervisores_Agencia] FOREIGN KEY([Agencia])
REFERENCES [PWST].[CATALOGOS_Agencias] ([Agencia])
GO

ALTER TABLE [PWST].[CATALOGOS_Supervisores] CHECK CONSTRAINT [FK_CATALOGOS_Supervisores_Agencia]
GO
