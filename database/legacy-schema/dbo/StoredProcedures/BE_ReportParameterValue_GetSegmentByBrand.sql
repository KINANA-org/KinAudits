




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportParameterValue_GetSegmentByBrand]
	@BrandIds varchar(MAX)
	AS
BEGIN
	if (SELECT COUNT(DISTINCT S.segmentId)
	FROm brands as B
	inner join segments as S
	ON B.segmentId = S.segmentId
	
	WHERE B.brandId IN (SELECT Value FROM rpt_FnSplit(@BrandIds))) > 1
	
	select '-99' 'Value'

	else 
	SELECT DISTINCT  S.segmentId 'Value'
	FROm brands as B
	inner join segments as S
	ON B.segmentId = S.segmentId
	WHERE B.brandId IN (SELECT Value FROM rpt_FnSplit(@BrandIds))
	

END

GO

