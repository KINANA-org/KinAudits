




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportParameterValue_GetPackUseId]
	@ProductIds varchar(MAX)
	AS
BEGIN
	if (SELECT COUNT(DISTINCT P.packUseId)
	FROm products as Prod
	Inner JOIN packs as P
	ON Prod.packId = p.packId
	WHERE Prod.productId IN (SELECT Value FROM rpt_FnSplit(@ProductIds))) > 1
	
	select '-99' 'Value'

	else 
	SELECT DISTINCT P.packUseId 'Value'
	FROm products as Prod
	Inner JOIN packs as P
	ON Prod.packId = p.packId
	WHERE Prod.productId IN (SELECT Value FROM rpt_FnSplit(@ProductIds))
	

END

GO

