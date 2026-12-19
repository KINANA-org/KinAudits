




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportParameterValue_GetSegment]
	@ProductIds varchar(MAX)
	AS
BEGIN
	if (SELECT COUNT(DISTINCT S.segmentId)
	FROm products as Prod
	Inner JOIN categories as C
	ON Prod.categoryId = C.categoryId
	inner join classifications as cla
	On cla.classificationId =C.classificationId
	inner join segments as S
	on S.segmentId =Cla.segmentId
	WHERE Prod.productId IN (SELECT Value FROM rpt_FnSplit(@ProductIds))) > 1
	
	select '-99' 'Value'

	else 
	SELECT DISTINCT  S.segmentId 'Value'
	FROm products as Prod
	Inner JOIN categories as C
	ON Prod.categoryId = C.categoryId
	inner join classifications as cla
	On cla.classificationId =C.classificationId
	inner join segments as S
	on S.segmentId =Cla.segmentId
	WHERE Prod.productId IN (SELECT Value FROM rpt_FnSplit(@ProductIds))
	

END

GO

