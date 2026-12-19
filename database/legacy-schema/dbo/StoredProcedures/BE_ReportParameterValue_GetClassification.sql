




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportParameterValue_GetClassification]
	@ProductIds varchar(MAX)
	AS
BEGIN
	if (SELECT COUNT(DISTINCT C.classificationId)
	FROm products as Prod
	Inner JOIN categories as C
	ON Prod.categoryId = C.categoryId
	inner join classifications as cla
	On cla.classificationId =C.classificationId
	WHERE Prod.productId IN (SELECT Value FROM rpt_FnSplit(@ProductIds))) > 1
	
	select '-99' 'Value'

	else 
	SELECT DISTINCT  C.classificationId 'Value'
	FROm products as Prod
	Inner JOIN categories as C
	ON Prod.categoryId = C.categoryId
	inner join classifications as cla
	On cla.classificationId =C.classificationId
	WHERE Prod.productId IN (SELECT Value FROM rpt_FnSplit(@ProductIds))
	

END

GO

