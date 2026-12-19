

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[RPT_LKP_Brands_GetByIds]
@headerGroupedBy	int,
@brandId			varchar(MAX)

AS
BEGIN
IF(@headerGroupedBy=3)
begin
Select brands.brandNameEN as brandName from brands Where brandId IN (Select Value from rpt_FnSplit(@brandId))
End
else IF(@headerGroupedBy=1)
begin
SELECT DISTINCT manufacturers.manufacturerNameEN as brandName
FROM            brands INNER JOIN
                         manufacturers ON brands.manufacturerId = manufacturers.manufacturerId
						 Where brandId IN (Select Value from rpt_FnSplit(@brandId))
END

END

GO

