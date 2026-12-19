




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportParameterValue_GetIndustryByBrand]
	@BrandIds varchar(MAX)
	AS
BEGIN
	if (SELECT COUNT(DISTINCT I.industryId)
	FROm brands as B
	inner join segments as S
	ON B.segmentId = S.segmentId
	inner join industries as I
	On I.industryId = S.industryId
	
	WHERE B.brandId IN (SELECT Value FROM rpt_FnSplit(@BrandIds))) > 1
	
	select '-99' 'Value'

	else 
	SELECT DISTINCT  I.industryId 'Value'
	FROm brands as B
	inner join segments as S
	ON B.segmentId = S.segmentId
	inner join industries as I
	On I.industryId = S.industryId
	WHERE B.brandId IN (SELECT Value FROM rpt_FnSplit(@BrandIds))
	

END

GO

